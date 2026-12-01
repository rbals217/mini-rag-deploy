
import httpx
from settings import Settings


# 설정 불러오기 (.env)
settings = Settings()

# FastAPI 주소
BASE_URL = "http://localhost:8000"

# 평가할 질문
question = "프랑켄슈타인 공연의 줄거리를 알려줘."

# 전체 공연 ID
concert_ids = [26]


def test_rag():
    url = f"{BASE_URL}/query"

    headers = {
        "X-Service-Token": settings.service_token
    }

    payload = {
        "question": question,
        "concert_ids": concert_ids,
        "top_k": 4
    }

    try:
        response = httpx.post(
            url,
            headers=headers,
            json=payload,
            timeout=60.0
        )

        response.raise_for_status()

        result = response.json()

        print("\n========== RAG 평가 테스트 ==========")
        print("질문:", question)
        print("\n[AI 답변]")
        print(result["answer"])

        print("\n[검색 출처]")
        for source in result["sources"]:
            print(
                f"- 공연명: {source['title']}, "
                f"항목: {source.get('fieldName', source.get('field_name', '항목 정보 없음'))}, "
                f"점수: {source['score']}"
            )
        print("\n[실행 과정]")
        print(" → ".join(result["trace"]))

        print("\n답변 보류 여부:", result["abstained"])
        print("====================================")

    except httpx.HTTPStatusError as e:
        print("API 오류:", e.response.status_code)
        print(e.response.text)

    except httpx.RequestError as e:
        print("서버 연결 오류:", e)


if __name__ == "__main__":
    test_rag()
