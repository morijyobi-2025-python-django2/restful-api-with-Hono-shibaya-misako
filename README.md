# restful-api-with-Hono-shibaya-misako
![alt text](<スクリーンショット 2026-02-09 180812.png>)


実装内容: Hono / Node.js / 起動: npm start -> src/server.js / ポート: 8000 / エンドポイント: GET /syllabi, GET /syllabi/, GET /syllabi/:id, GET /syllabi/:id/ (一覧・詳細) / POST /syllabi, POST /syllabi/ (新規作成、subject_name / academic_year / instructor 必須) / PUT /syllabi/:id, PUT /syllabi/:id/ (全更新) / PATCH /syllabi/:id, PATCH /syllabi/:id/ (部分更新) / DELETE /syllabi/:id, DELETE /syllabi/:id/ (削除は204を返す) / 追加対応: 末尾スラッシュ対応、POSTバリデーション、204空応答の返却、undici duplex 設定を行い test_api.sh に合わせた挙動を実装しました。

実装名: Hono REST API
作成者: 柴谷美沙子
作成日時: 26/02/09 02:10