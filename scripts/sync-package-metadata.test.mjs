import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { test } from 'node:test'

const runner = join(import.meta.dirname, 'sync-package-metadata.mjs')
const version = 'v9.8.7'
const digest = '3b'.repeat(32)
const releaseDate = '2026-10-12'

function generate(t, ...args) {
  const output = mkdtempSync(join(tmpdir(), 'henkan-packages-'))
  t.after(() => rmSync(output, { recursive: true, force: true }))
  const result = spawnSync(process.execPath, [runner, `--output=${output}`, `--version=${version}`, ...args], { encoding: 'utf8' })
  return { ...result, files: readdirSync(output), read: (path) => readFileSync(join(output, path), 'utf8') }
}

test('all recipes share the release version, timestamp and checksums', (t) => {
  const result = generate(t, `--sourceSha=${digest}`, `--dmgSha=${digest}`, `--installerSha=${digest}`,
    `--appimageSha=${digest}`, `--releaseDate=${releaseDate}`)
  assert.equal(result.status, 0, result.stderr)
  assert.deepEqual(result.files.sort(), ['aur', 'chocolatey', 'homebrew', 'nix', 'winget'])
  assert.match(result.read('aur/PKGBUILD'), new RegExp(`^pkgver=9\\.8\\.7$[\\s\\S]*${digest}`, 'm'))
  assert.ok(result.read('aur/.SRCINFO').includes(`Henkan-9.8.7.AppImage::https://github.com/kaanreal/henkan/releases/download/${version}/Henkan-${version}-linux.AppImage`))
  assert.ok(result.read('homebrew/Casks/henkan.rb').includes('version "9.8.7"'))
  assert.ok(result.read('homebrew/Formula/henkan-cli.rb').includes(`/archive/refs/tags/${version}.tar.gz`))
  assert.ok(result.read('nix/package.nix').includes(`sha256-${Buffer.from(digest, 'hex').toString('base64')}`))
  const winget = result.read('winget/henkan.installer.yaml')
  assert.ok(winget.includes('DisplayVersion: 9.8.7'))
  assert.ok(winget.includes(`ReleaseDate: ${releaseDate}`))
  assert.ok(winget.includes(`InstallerSha256: ${digest.toUpperCase()}`))
  for (const path of ['chocolatey/tools/chocolateyinstall.ps1', 'winget/henkan.installer.yaml']) {
    assert.ok(result.read(path).includes(`/download/${version}/Henkan-${version}-windows-setup.exe`))
  }
  assert.ok(result.read('chocolatey/henkan.nuspec').includes('<version>9.8.7</version>'))
})

test('Chocolatey rendering only requires its installer digest', (t) => {
  const result = generate(t, '--target=chocolatey', `--installerSha=${digest}`)
  assert.equal(result.status, 0, result.stderr)
  assert.deepEqual(result.files, ['chocolatey'])
  assert.ok(result.read('chocolatey/tools/chocolateyinstall.ps1').includes(digest))
  assert.ok(result.read('chocolatey/tools/chocolateyuninstall.ps1').includes('Uninstall-ChocolateyPackage'))
})

test('invalid digests fail before writing files', (t) => {
  const result = generate(t, '--target=winget', '--installerSha=invalid', `--releaseDate=${releaseDate}`)
  assert.equal(result.status, 1)
  assert.match(result.stderr, /invalid --installerSha/)
  assert.deepEqual(result.files, [])
})
