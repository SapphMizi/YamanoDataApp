-- データの内容を確認してから修正するスクリプト
-- このスクリプトは段階的に実行してください

-- ステップ1: text[]配列の内容を詳細に確認
SELECT 
  id, 
  year, 
  band,
  musics,
  members,
  array_length(musics, 1) as musics_length,
  array_length(members, 1) as members_length
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- ステップ2: musics配列の各要素を個別に確認
SELECT 
  id,
  year,
  band,
  unnest(musics) as music_item,
  row_number() OVER (PARTITION BY id ORDER BY ordinality) as item_number
FROM year_entries, unnest(musics) WITH ORDINALITY
WHERE year >= 2025
ORDER BY id, item_number;

-- ステップ3: members配列の各要素を個別に確認
SELECT 
  id,
  year,
  band,
  unnest(members) as member_item,
  row_number() OVER (PARTITION BY id ORDER BY ordinality) as item_number
FROM year_entries, unnest(members) WITH ORDINALITY
WHERE year >= 2025
ORDER BY id, item_number;

-- ステップ4: 有効なJSONかどうかをテスト
SELECT 
  id,
  year,
  band,
  music_item,
  CASE 
    WHEN music_item ~ '^[\[\{]' THEN 'JSON-like'
    ELSE 'Text-like'
  END as item_type,
  CASE 
    WHEN music_item ~ '^[\[\{]' THEN 
      CASE 
        WHEN music_item::jsonb IS NOT NULL THEN 'Valid JSON'
        ELSE 'Invalid JSON'
      END
    ELSE 'Not JSON'
  END as json_status
FROM (
  SELECT 
    id,
    year,
    band,
    unnest(musics) as music_item
  FROM year_entries
  WHERE year >= 2025
) AS expanded
ORDER BY id, music_item;

-- ステップ5: 問題のあるデータを修正
-- まず、JSONでない文字列を適切なJSONオブジェクトに変換
UPDATE year_entries 
SET musics_temp = (
  SELECT jsonb_agg(
    CASE 
      WHEN elem ~ '^[\[\{]' THEN
        -- JSONのような形式の場合は、JSONとして解析を試行
        CASE 
          WHEN elem::jsonb IS NOT NULL THEN elem::jsonb
          ELSE jsonb_build_object('title', elem)
        END
      ELSE
        -- 通常の文字列の場合は、titleプロパティを持つオブジェクトに変換
        jsonb_build_object('title', elem, 'soloists', '[]'::jsonb)
    END
  )
  FROM unnest(musics::text[]) AS elem
)
WHERE musics IS NOT NULL 
  AND pg_typeof(musics) = 'text[]'::regtype;

UPDATE year_entries 
SET members_temp = (
  SELECT jsonb_agg(
    CASE 
      WHEN elem ~ '^[\[\{]' THEN
        -- JSONのような形式の場合は、JSONとして解析を試行
        CASE 
          WHEN elem::jsonb IS NOT NULL THEN elem::jsonb
          ELSE jsonb_build_object('name', elem)
        END
      ELSE
        -- 通常の文字列の場合は、nameプロパティを持つオブジェクトに変換
        jsonb_build_object('name', elem)
    END
  )
  FROM unnest(members::text[]) AS elem
)
WHERE members IS NOT NULL 
  AND pg_typeof(members) = 'text[]'::regtype;

-- ステップ6: 変換結果を確認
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
