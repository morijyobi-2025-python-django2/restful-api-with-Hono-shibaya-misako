#!/bin/bash

# OpenAPI仕様に基づくSyllabus APIテストスクリプト
# Usage: ./test_api.sh

# set -e

# カラー設定
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ベースURL
BASE_URL="http://localhost:8000/syllabi"

# サーバ起動チェックと自動起動関数
start_server_if_needed() {
    # サーバが応答するか確認 (curlの終了ステータスで判断)
    if ! curl -sS --fail -o /dev/null "$BASE_URL/" 2>/dev/null; then
        echo "サーバが起動していないため、ローカルサーバを起動します..."
        nohup npm start > /tmp/test_server.log 2>&1 &
        SERVER_PID=$!
        # サーバが立ち上がるまで待機（最大15秒）
        for i in {1..30}; do
            sleep 0.5
            if curl -sS --fail -o /dev/null "$BASE_URL/" 2>/dev/null; then
                break
            fi
        done
        if ! curl -sS --fail -o /dev/null "$BASE_URL/" 2>/dev/null; then
            echo "サーバの起動に失敗しました。ログ: /tmp/test_server.log"
            exit 1
        fi
        # スクリプト終了時にサーバを停止
        trap 'kill $SERVER_PID 2>/dev/null || true' EXIT
    fi
}

# 結果を格納する変数
PASSED=0
FAILED=0

echo "=================================================================="
echo "OpenAPI仕様に基づく Syllabus API テスト"
echo "=================================================================="
echo ""
echo "ベースURL: $BASE_URL"
echo "テスト開始: $(date)"
echo ""
start_server_if_needed
echo ""

# ヘルパー関数: HTTPステータスコードのチェック
check_status() {
    local expected=$1
    local actual=$2
    local test_name=$3
    
    if [ "$expected" = "$actual" ]; then
        echo -e "${GREEN}✓${NC} $test_name - ステータス: $actual"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗${NC} $test_name - 期待値: $expected, 実際: $actual"
        ((FAILED++))
        return 1
    fi
}

# ヘルパー関数: JSONフィールドの存在チェック
check_field() {
    local json=$1
    local field=$2
    local test_name=$3
    
    if echo "$json" | python3 -c "import sys, json; data=json.load(sys.stdin); sys.exit(0 if '$field' in data else 1)" 2>/dev/null; then
        echo -e "${GREEN}✓${NC} $test_name - フィールド '$field' が存在"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗${NC} $test_name - フィールド '$field' が存在しません"
        ((FAILED++))
        return 1
    fi
}

echo "=================================================================="
echo "テスト 1: GET /syllabi/ - シラバス一覧取得"
echo "=================================================================="
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "200" "$STATUS" "GET /syllabi/"
if [ "$STATUS" = "200" ]; then
    echo "$BODY" | python3 -m json.tool > /tmp/test1.json 2>/dev/null || echo "$BODY" > /tmp/test1.json
    echo "レスポンス例 (最初の20行):"
    cat /tmp/test1.json | head -20
fi
echo ""

echo "=================================================================="
echo "テスト 2: POST /syllabi/ - シラバス新規登録"
echo "=================================================================="
PAYLOAD='{
  "subject_name": "テスト用科目",
  "academic_year": 2025,
  "instructor": "テスト教員",
  "instructor_type": "実務教員",
  "teaching_method": "講義&演習",
  "class_hours": 30,
  "semester": "後期",
  "eligible_departments": ["高度情報工学科", "情報システム科"],
  "course_overview": "これはテスト用のシラバスです。",
  "class_schedule": [
    {
      "order": 1,
      "class_hours": 2,
      "content": "オリエンテーション"
    },
    {
      "order": 2,
      "class_hours": 2,
      "content": "基礎学習"
    }
  ]
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "201" "$STATUS" "POST /syllabi/"
if [ "$STATUS" = "201" ]; then
    echo "$BODY" | python3 -m json.tool > /tmp/test2.json 2>/dev/null || echo "$BODY" > /tmp/test2.json
    check_field "$BODY" "id" "POST /syllabi/ レスポンス"
    
    # IDを取得
    CREATED_ID=$(echo "$BODY" | python3 -c "import sys, json; print(json.load(sys.stdin).get('id', ''))" 2>/dev/null)
    echo "作成されたシラバスID: $CREATED_ID"
    echo "レスポンス例:"
    cat /tmp/test2.json | head -30
fi
echo ""

# 以降のテストで使用するIDを取得
if [ -z "$CREATED_ID" ]; then
    echo -e "${YELLOW}警告: 新規作成したIDが取得できなかったため、既存のIDを使用します${NC}"
    CREATED_ID=$(curl -s "$BASE_URL/" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data['results'][0]['id'] if data.get('results') else 1)" 2>/dev/null)
fi

echo "=================================================================="
echo "テスト 3: GET /syllabi/{id}/ - シラバス詳細取得"
echo "=================================================================="
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/$CREATED_ID/")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "200" "$STATUS" "GET /syllabi/$CREATED_ID/"
if [ "$STATUS" = "200" ]; then
    echo "$BODY" | python3 -m json.tool > /tmp/test3.json 2>/dev/null || echo "$BODY" > /tmp/test3.json
    check_field "$BODY" "id" "GET /syllabi/{id}/ レスポンス"
    check_field "$BODY" "subject_name" "GET /syllabi/{id}/ レスポンス"
    check_field "$BODY" "class_schedule" "GET /syllabi/{id}/ レスポンス"
    echo "レスポンス例 (最初の30行):"
    cat /tmp/test3.json | head -30
fi
echo ""

echo "=================================================================="
echo "テスト 4: PUT /syllabi/{id}/ - シラバス全更新"
echo "=================================================================="
PAYLOAD='{
  "subject_name": "更新後のテスト科目",
  "academic_year": 2026,
  "instructor": "更新後の教員",
  "instructor_type": "専任教員",
  "teaching_method": "実習",
  "class_hours": 45,
  "semester": "前期",
  "course_overview": "これは全更新されたシラバスです。"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT "$BASE_URL/$CREATED_ID/" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "200" "$STATUS" "PUT /syllabi/$CREATED_ID/"
if [ "$STATUS" = "200" ]; then
    echo "$BODY" | python3 -m json.tool > /tmp/test4.json 2>/dev/null || echo "$BODY" > /tmp/test4.json
    check_field "$BODY" "id" "PUT /syllabi/{id}/ レスポンス"
    echo "レスポンス例 (最初の25行):"
    cat /tmp/test4.json | head -25
fi
echo ""

echo "=================================================================="
echo "テスト 5: PATCH /syllabi/{id}/ - シラバス部分更新"
echo "=================================================================="
PAYLOAD='{
  "subject_name": "部分更新後のテスト科目",
  "instructor": "部分更新後の教員"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X PATCH "$BASE_URL/$CREATED_ID/" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "200" "$STATUS" "PATCH /syllabi/$CREATED_ID/"
if [ "$STATUS" = "200" ]; then
    echo "$BODY" | python3 -m json.tool > /tmp/test5.json 2>/dev/null || echo "$BODY" > /tmp/test5.json
    check_field "$BODY" "id" "PATCH /syllabi/{id}/ レスポンス"
    echo "レスポンス例 (最初の25行):"
    cat /tmp/test5.json | head -25
fi
echo ""

echo "=================================================================="
echo "テスト 6: DELETE /syllabi/{id}/ - シラバス削除"
echo "=================================================================="
RESPONSE=$(curl -s -w "\n%{http_code}" -X DELETE "$BASE_URL/$CREATED_ID/")
BODY=$(echo "$RESPONSE" | sed '$d')
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "204" "$STATUS" "DELETE /syllabi/$CREATED_ID/"
echo ""

echo "=================================================================="
echo "テスト 7: GET /syllabi/{id}/ - 削除確認 (404エラー期待)"
echo "=================================================================="
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/$CREATED_ID/")
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "404" "$STATUS" "GET /syllabi/$CREATED_ID/ (削除後)"
echo ""

echo "=================================================================="
echo "テスト 8: GET /syllabi/99999/ - 存在しないID (404エラー期待)"
echo "=================================================================="
RESPONSE=$(curl -s -w "\n%{http_code}" "$BASE_URL/99999/")
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "404" "$STATUS" "GET /syllabi/99999/"
echo ""

echo "=================================================================="
echo "テスト 9: POST /syllabi/ - 必須フィールド欠落 (400エラー期待)"
echo "=================================================================="
PAYLOAD='{
  "instructor": "教員名のみ"
}'

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")
STATUS=$(echo "$RESPONSE" | tail -n 1)

check_status "400" "$STATUS" "POST /syllabi/ (必須フィールド欠落)"
echo ""

echo "=================================================================="
echo "テスト結果サマリー"
echo "=================================================================="
TOTAL=$((PASSED + FAILED))
echo -e "合計テスト数: $TOTAL"
echo -e "${GREEN}成功: $PASSED${NC}"
echo -e "${RED}失敗: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ 全てのテストが成功しました！${NC}"
    exit 0
else
    echo -e "${RED}✗ いくつかのテストが失敗しました${NC}"
    exit 1
fi