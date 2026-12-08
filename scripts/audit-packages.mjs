import { readFileSync } from 'node:fs'
import { resolve } from 'node:path'

const root = resolve(import.meta.dirname, '..')
const read = (path) => readFileSync(resolve(root, path), 'utf8')
const version = JSON.parse(read('package.json')).version
const failures = []
const check = (condition, message) => { if (!condition) failures.push(message) }

const packageLock = JSON.parse(read('package-lock.json'))
check(packageLock.version === version, 'package-lock.json top-level version is out of sync')
check(packageLock.packages?.['']?.version === version, 'package-lock.json root package version is out of sync')
check(JSON.parse(read('src/wasm/package.json')).version === version, 'src/wasm/package.json version is out of sync')
check(JSON.parse(read('src-tauri/tauri.conf.json')).version === version, 'tauri.conf.json version is out of sync')
check(new RegExp(`^version = "${version.replaceAll('.', '\\.') }"$`, 'm').test(read('src-tauri/Cargo.toml')), 'Cargo.toml version is out of sync')
check(new RegExp(`^\\[\\[package\\]\\]\\s+name = "henkan"\\s+version = "${version.replaceAll('.', '\\.') }"$`, 'm').test(read('src-tauri/Cargo.lock')), 'Cargo.lock version is out of sync')

const versioned = [
  'packaging/aur/PKGBUILD',
  'packaging/aur/.SRCINFO',
  'packaging/chocolatey/henkan.nuspec',
  'packaging/chocolatey/tools/chocolateyinstall.ps1',
  'packaging/homebrew/Casks/henkan.rb',
  'packaging/homebrew/Formula/henkan-cli.rb',
  'packaging/nix/package.nix',
  'packaging/winget/henkan.yaml',
  'packaging/winget/henkan.installer.yaml',
  'packaging/winget/henkan.locale.en-US.yaml',
]
const snapshotVersion = read('packaging/nix/package.nix').match(/version = "([^"]+)"/)?.[1]
check(Boolean(snapshotVersion), 'nix package: missing snapshot version')
for (const path of versioned) {
  const contents = read(path)
  check(contents.includes(snapshotVersion), `${path}: package snapshot versions are out of sync`)
  check(!contents.includes('CHANGE_ME'), `${path}: contains a placeholder checksum`)
  check(!contents.includes('â'), `${path}: contains mojibake`)
}

const winget = read('packaging/winget/henkan.installer.yaml')
const chocolatey = read('packaging/chocolatey/tools/chocolateyinstall.ps1')
const installerSha = winget.match(/^\s+InstallerSha256: ([A-Fa-f0-9]{64})$/m)?.[1]?.toLowerCase()
check(Boolean(installerSha) && chocolatey.includes(`'${installerSha}'`), 'Chocolatey and winget: Windows installer checksums differ')
const aurBuild = read('packaging/aur/PKGBUILD')
const aurInfo = read('packaging/aur/.SRCINFO')
const appimageSha = aurBuild.match(/'([a-f0-9]{64})'/)?.[1]
check(Boolean(appimageSha) && aurInfo.includes(`sha256sums = ${appimageSha}`), 'AUR: PKGBUILD and .SRCINFO checksums differ')
check(Boolean(appimageSha) && read('packaging/nix/package.nix').includes(`sha256-${Buffer.from(appimageSha, 'hex').toString('base64')}`), 'AUR and Nix: AppImage checksums differ')
check(winget.includes('ManifestVersion: 1.10.0'), 'winget: use the supported 1.10 schema')
check(winget.includes(`Henkan-v${snapshotVersion}-windows-setup.exe`), 'winget: installer filename does not match the package snapshot')
check(winget.includes(`DisplayVersion: ${snapshotVersion}`), 'winget: Apps & Features version is out of sync')
check(winget.includes("DefaultInstallLocation: '%LOCALAPPDATA%\\Henkan'"), 'winget: missing default install location')
check(winget.includes('RelativeFilePath: Henkan.exe'), 'winget: missing primary application metadata')

const readme = read('README.md')
for (const manager of ['AUR', 'Nix', 'Homebrew', 'winget', 'Chocolatey']) {
  check(readme.toLowerCase().includes(manager.toLowerCase()), `README: missing ${manager}`)
}

if (failures.length) {
  console.error(failures.map((failure) => `- ${failure}`).join('\n'))
  process.exit(1)
}
console.log(`package audit passed (app ${version}, package snapshot ${snapshotVersion})`)
