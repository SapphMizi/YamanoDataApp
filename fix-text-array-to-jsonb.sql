-- text[]からjsonbへの変換（サブクエリなし）
-- このスクリプトは段階的に実行してください

-- ステップ1: 現在のデータを確認
SELECT 
  id, 
  year, 
  band,
  musics as current_musics,
  members as current_members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC
LIMIT 2;

-- ステップ2: 新しいカラムを一時的に作成
ALTER TABLE year_entries 
ADD COLUMN musics_temp jsonb DEFAULT '[]'::jsonb;

ALTER TABLE year_entries 
ADD COLUMN members_temp jsonb DEFAULT '[]'::jsonb;

-- ステップ3: text[]データをjsonbに変換して一時カラムに保存
UPDATE year_entries 
SET musics_temp = (
  SELECT jsonb_agg(elem::jsonb) 
  FROM unnest(musics::text[]) AS elem
)
WHERE musics IS NOT NULL 
  AND pg_typeof(musics) = 'text[]'::regtype;

UPDATE year_entries 
SET members_temp = (
  SELECT jsonb_agg(elem::jsonb) 
  FROM unnest(members::text[]) AS elem
)
WHERE members IS NOT NULL 
  AND pg_typeof(members) = 'text[]'::regtype;

-- ステップ4: 変換結果を確認
SELECT 
  id, 
  year, 
  band,
  musics as original_musics,
  musics_temp as converted_musics,
  members as original_members,
  members_temp as converted_members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- ステップ5: 元のカラムを削除して、一時カラムを正式なカラムに変更
ALTER TABLE year_entries DROP COLUMN musics;
ALTER TABLE year_entries DROP COLUMN members;

ALTER TABLE year_entries RENAME COLUMN musics_temp TO musics;
ALTER TABLE year_entries RENAME COLUMN members_temp TO members;

-- ステップ6: カラムの制約を追加
ALTER TABLE year_entries 
ALTER COLUMN musics SET DEFAULT '[]'::jsonb;

ALTER TABLE year_entries 
ALTER COLUMN members SET DEFAULT '[]'::jsonb;

-- ステップ7: 最終確認
SELECT 
  id, 
  year, 
  band,
  pg_typeof(musics) as musics_type,
  pg_typeof(members) as members_type,
  musics,
  members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- ステップ8: JSONB配列内の文字列要素をオブジェクトに変換
UPDATE year_entries 
SET musics = (
  SELECT jsonb_agg(
    CASE 
      WHEN jsonb_typeof(elem) = 'string' THEN
        elem::jsonb
      ELSE
        elem
    END
  )
  FROM jsonb_array_elements(musics) AS elem
)
WHERE musics IS NOT NULL 
  AND jsonb_typeof(musics) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(musics) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

UPDATE year_entries 
SET members = (
  SELECT jsonb_agg(
    CASE 
      WHEN jsonb_typeof(elem) = 'string' THEN
        elem::jsonb
      ELSE
        elem
    END
  )
  FROM jsonb_array_elements(members) AS elem
)
WHERE members IS NOT NULL 
  AND jsonb_typeof(members) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(members) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

-- ステップ9: 最終結果確認
SELECT 
  id, 
  year, 
  band,
  musics,
  members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;
