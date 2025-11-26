/**
 * Supabase Keep-Alive Script
 *
 * このスクリプトはSupabaseのREST APIに対して軽量なSELECTを実行し、
 * 無料プラン環境がスリープしないようにします。
 *
 * 必要な環境変数:
 * - SUPABASE_URL                : https://<project>.supabase.co
 * - SUPABASE_SERVICE_ROLE_KEY   : サービスロールキー（GitHub Secrets推奨）
 *
 * 使い方:
 *   node tools/keep-supabase-awake.mjs
 */

const SUPABASE_URL = process.env.SUPABASE_URL
const SUPABASE_SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY
const TARGET_TABLE = process.env.SUPABASE_KEEPALIVE_TABLE ?? 'year_entries'

if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
  console.error(
    '環境変数 SUPABASE_URL と SUPABASE_SERVICE_ROLE_KEY の両方が必要です。'
  )
  process.exit(1)
}

const endpoint = `${SUPABASE_URL}/rest/v1/${TARGET_TABLE}?select=id&limit=1`

async function main() {
  const startedAt = new Date()
  console.log(`[keepalive] ${startedAt.toISOString()} - ${endpoint} を呼び出します`)

  const response = await fetch(endpoint, {
    headers: {
      apikey: SUPABASE_SERVICE_ROLE_KEY,
      Authorization: `Bearer ${SUPABASE_SERVICE_ROLE_KEY}`
    }
  })

  if (!response.ok) {
    const text = await response.text()
    throw new Error(`Supabase呼び出しに失敗しました: ${response.status} ${text}`)
  }

  const payload = await response.json()
  console.log(
    `[keepalive] 成功: 取得レコード数=${Array.isArray(payload) ? payload.length : 0}`
  )
}

main()
  .then(() => {
    console.log('[keepalive] 完了')
  })
  .catch((error) => {
    console.error('[keepalive] 失敗', error)
    process.exit(1)
  })
