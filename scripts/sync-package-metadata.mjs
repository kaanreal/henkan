import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import { parseArgs } from 'node:util'

const root = resolve(import.meta.dirname, '..')
const { values: args } = parseArgs({ options: {
  version: { type: 'string' },
  sourceSha: { type: 'string' },
  dmgSha: { type: 'string' },
  installerSha: { type: 'string' },
  appimageSha: { type: 'string' },
  releaseDate: { type: 'string' },
  target: { type: 'string', default: 'all' },
  output: { type: 'string' },
} })
const requirements = {
  aur: ['appimageSha'],
  chocolatey: ['installerSha'],
  homebrew: ['sourceSha', 'dmgSha'],
  nix: ['appimageSha'],
  winget: ['installerSha', 'releaseDate'],
}
const targets = args.target === 'all' ? Object.keys(requirements) : [args.target]
if (!targets.every((target) => Object.hasOwn(requirements, target))) {
  throw new Error(`Unknown package target: ${args.target}`)
}

const version = args.version?.replace(/^v/, '')
if (!/^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/.test(version ?? '')) {
  throw new Error('Expected --version to be a stable version such as 1.9.0')
}
for (const key of new Set(targets.flatMap((target) => requirements[target]))) {
  const pattern = key === 'releaseDate' ? /^\d{4}-\d{2}-\d{2}$/ : /^[a-f0-9]{64}$/i
  if (!pattern.test(args[key] ?? '')) throw new Error(`Missing or invalid --${key}`)
}

const tag = `v${version}`
const releases = 'https://github.com/kaanreal/henkan/releases'
const asset = (suffix) => `${releases}/download/${tag}/Henkan-${tag}-${suffix}`
const rendered = new Map()
function edit(path, replacements = []) {
  let contents = readFileSync(resolve(root, 'packaging', path), 'utf8')
  for (const [pattern, value] of replacements) {
    if (!pattern.test(contents)) throw new Error(`${path}: missing ${pattern}`)
    contents = contents.replace(pattern, value)
  }
  rendered.set(path, contents)
}

for (const target of targets) {
  switch (target) {
    case 'aur': {
      const recipe = readFileSync(resolve(root, 'packaging/aur/PKGBUILD'), 'utf8')
      const versionChanged = !recipe.includes(`\npkgver=${version}\n`)
      edit('aur/PKGBUILD', [
        [/^pkgver=.*/m, `pkgver=${version}`],
        ...(versionChanged ? [[/^pkgrel=.*/m, 'pkgrel=1']] : []),
        [/'[0-9a-f]{64}'/, `'${args.appimageSha}'`],
      ])
      edit('aur/.SRCINFO', [
        [/^\tpkgver = .*/m, `\tpkgver = ${version}`],
        ...(versionChanged ? [[/^\tpkgrel = .*/m, '\tpkgrel = 1']] : []),
        [/^\tsource = Henkan-.*AppImage$/m, `\tsource = Henkan-${version}.AppImage::${asset('linux.AppImage')}`],
        [/^\tsha256sums = [0-9a-f]{64}/m, `\tsha256sums = ${args.appimageSha}`],
      ])
      edit('aur/LICENSE')
      break
    }
    case 'homebrew':
      edit('homebrew/Casks/henkan.rb', [
        [/version "[^"]+"/, `version "${version}"`],
        [/sha256 "[0-9a-f]+"/, `sha256 "${args.dmgSha}"`],
      ])
      edit('homebrew/Formula/henkan-cli.rb', [
        [/tags\/v[^/]+\.tar\.gz/, `tags/${tag}.tar.gz`],
        [/sha256 "[0-9a-f]+"/, `sha256 "${args.sourceSha}"`],
      ])
      break
    case 'nix':
      edit('nix/package.nix', [
        [/version = "[^"]+"/, `version = "${version}"`],
        [/hash = "sha256-[^"]+"/, `hash = "sha256-${Buffer.from(args.appimageSha, 'hex').toString('base64')}"`],
      ])
      break
    case 'winget': {
      const packageVersion = [/^PackageVersion: .*/m, `PackageVersion: ${version}`]
      edit('winget/henkan.yaml', [packageVersion])
      edit('winget/henkan.installer.yaml', [
        packageVersion,
        [/^ReleaseDate: .*/m, `ReleaseDate: ${args.releaseDate}`],
        [/^(\s+DisplayVersion:) .*/m, `$1 ${version}`],
        [/^(\s+InstallerUrl:) .*/m, `$1 ${asset('windows-setup.exe')}`],
        [/^(\s+InstallerSha256:) .*/m, `$1 ${args.installerSha.toUpperCase()}`],
      ])
      edit('winget/henkan.locale.en-US.yaml', [
        packageVersion,
        [/\/releases\/tag\/v[^\s]+/, `/releases/tag/${tag}`],
      ])
      break
    }
    case 'chocolatey':
      edit('chocolatey/henkan.nuspec', [
        [/<version>[^<]+<\/version>/, `<version>${version}</version>`],
        [/\/releases\/tag\/v[^<]+/, `/releases/tag/${tag}`],
      ])
      edit('chocolatey/tools/chocolateyinstall.ps1', [
        [/https:\/\/[^'\s]+-windows-setup\.exe/, asset('windows-setup.exe')],
        [/checksum64\s+= '[0-9a-f]+'/i, `checksum64     = '${args.installerSha}'`],
      ])
      edit('chocolatey/tools/chocolateyuninstall.ps1')
      break
  }
}

for (const [path, contents] of rendered) {
  const file = resolve(args.output ?? resolve(root, 'packaging'), path)
  mkdirSync(dirname(file), { recursive: true })
  writeFileSync(file, contents)
}
console.log(`Rendered ${targets.join(', ')} package metadata for ${tag}`)
