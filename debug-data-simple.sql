-- シンプルなデータ確認スクリプト
-- このスクリプトは段階的に実行してください

-- ステップ1: text[]配列の内容を確認（型エラーを回避）
SELECT 
  id, 
  year, 
  band,
  musics,
  members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- ステップ2: musics配列の各要素を個別に確認
SELECT 
  id,
  year,
  band,
  unnest(musics::text[]) as music_item,
  row_number() OVER (PARTITION BY id ORDER BY ordinality) as item_number
FROM year_entries, unnest(musics::text[]) WITH ORDINALITY
WHERE year >= 2025
ORDER BY id, item_number;

-- ステップ3: members配列の各要素を個別に確認
SELECT 
  id,
  year,
  band,
  unnest(members::text[]) as member_item,
  row_number() OVER (PARTITION BY id ORDER BY ordinality) as item_number
FROM year_entries, unnest(members::text[]) WITH ORDINALITY
WHERE year >= 2025
ORDER BY id, item_number;

-- ステップ4: データの形式を分析
SELECT 
  id,
  year,
  band,
  music_item,
  CASE 
    WHEN music_item ~ '^[\[\{]' THEN 'JSON-like'
    ELSE 'Plain Text'
  END as item_type,
  length(music_item) as item_length,
  left(music_item, 50) as preview
FROM (
  SELECT 
    id,
    year,
    band,
    unnest(musics::text[]) as music_item
  FROM year_entries
  WHERE year >= 2025
) AS expanded
ORDER BY id, music_item;

-- ステップ5: 問題のあるJSON要素を特定
SELECT 
  id,
  year,
  band,
  music_item,
  CASE 
    WHEN music_item ~ '^[\[\{]' THEN
      CASE 
        WHEN music_item ~ '^\[' THEN 'Array JSON'
        WHEN music_item ~ '^\{' THEN 'Object JSON'
        ELSE 'Other JSON'
      END
    ELSE
      'Plain Text'
  END as json_type
FROM (
  SELECT 
    id,
    year,
    band,
    unnest(musics::text[]) as music_item
  FROM year_entries
  WHERE year >= 2025
) AS expanded
ORDER BY id, music_item;
