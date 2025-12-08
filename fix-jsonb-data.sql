-- JSONBフィールドのデータを修正するSQLスクリプト

-- 1. 現在のデータの状況を確認
SELECT id, year, band, musics, members FROM year_entries 
WHERE musics IS NOT NULL 
ORDER BY year DESC 
LIMIT 5;

-- 2. 文字列化されたJSONデータを正しい形式に修正
-- musicsフィールドの修正
UPDATE year_entries 
SET musics = (
  SELECT COALESCE(
    jsonb_agg(
      CASE 
        WHEN jsonb_typeof(music_item) = 'string' THEN
          -- 文字列の場合は、JSONとして解析してオブジェクトに変換
          music_item::jsonb
        ELSE
          -- 既にオブジェクトの場合はそのまま
          music_item
      END
    ),
    '[]'::jsonb
  )
  FROM jsonb_array_elements(musics::jsonb) AS music_item
)
WHERE musics IS NOT NULL 
  AND jsonb_typeof(musics::jsonb) = 'array'
  AND jsonb_array_length(musics::jsonb) > 0
  AND jsonb_typeof((musics::jsonb)->0) = 'string';

-- membersフィールドの修正（同様の問題がある場合）
UPDATE year_entries 
SET members = (
  SELECT COALESCE(
    jsonb_agg(
      CASE 
        WHEN jsonb_typeof(member_item) = 'string' THEN
          -- 文字列の場合は、JSONとして解析してオブジェクトに変換
          member_item::jsonb
        ELSE
          -- 既にオブジェクトの場合はそのまま
          member_item
      END
    ),
    '[]'::jsonb
  )
  FROM jsonb_array_elements(members::jsonb) AS member_item
)
WHERE members IS NOT NULL 
  AND jsonb_typeof(members::jsonb) = 'array'
  AND jsonb_array_length(members::jsonb) > 0
  AND jsonb_typeof((members::jsonb)->0) = 'string';

-- 3. 修正結果を確認
SELECT id, year, band, musics, members FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;
