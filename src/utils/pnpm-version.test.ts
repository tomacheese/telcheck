import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { describe, it } from 'node:test'

// このテストは tsx で src/utils から CommonJS として実行されるため、__dirname の 2 階層上がリポジトリのルートになる
// eslint-disable-next-line unicorn/prefer-module
const ROOT = path.join(__dirname, '../..')

/**
 * リポジトリ内のファイルを読み込む
 * @param relativePath リポジトリのルートからの相対パス
 * @returns ファイルの内容
 */
function read(relativePath: string): string {
  return fs.readFileSync(path.join(ROOT, relativePath), 'utf8')
}

/**
 * 正規表現の最初のキャプチャグループを取り出す
 * @param text 対象の文字列
 * @param pattern キャプチャグループを 1 つ持つ正規表現
 * @param label 見つからなかったときのエラーに使うファイル名
 * @returns キャプチャした文字列
 */
function extract(text: string, pattern: RegExp, label: string): string {
  const match = pattern.exec(text)
  assert.ok(match?.[1], `${label} から pnpm の版を取得できませんでした`)
  return match[1]
}

describe('pnpm の版の一致', () => {
  it('Dockerfile と devcontainer が package.json の packageManager と同じ版を使う', () => {
    const packageManager = extract(
      read('package.json'),
      /"packageManager":\s*"pnpm@(\d+\.\d+\.\d+)/,
      'package.json'
    )
    const dockerfile = extract(
      read('Dockerfile'),
      /ghcr\.io\/pnpm\/pnpm:(\d+\.\d+\.\d+)-alpine/,
      'Dockerfile'
    )
    const devcontainer = extract(
      read('.devcontainer/devcontainer.json'),
      /pnpm@(\d+\.\d+\.\d+)/,
      '.devcontainer/devcontainer.json'
    )

    assert.equal(dockerfile, packageManager)
    assert.equal(devcontainer, packageManager)
  })
})
