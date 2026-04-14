# pylint: disable=import-outside-toplevel


from pydantic import SecretStr
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    OPENAI_API_BASE: str = "http://localhost:4141"
    OPENAI_API_KEY: str = "dummy"

    SERPAPI_API_KEY: str = "xxx"  # 从 https://serpapi.com/dashboard 复制
    VOLCENGINE_API_BASE: str = "https://ark.cn-beijing.volces.com/api/v3"
    VOLCENGINE_ITEM_API_KEY: str = "xxx"


settings = Settings()


def test_chat() -> None:
    from langchain_openai import ChatOpenAI

    chat = ChatOpenAI(
        base_url=settings.OPENAI_API_BASE,
        api_key=SecretStr(settings.OPENAI_API_KEY),
        model="gpt-3.5-turbo",
        max_completion_tokens=1024,
    )
    resp = chat.invoke("你好")
    print(resp.content)


def test_google_search() -> None:
    from langchain_classic.agents import AgentExecutor, create_react_agent
    from langchain_community.agent_toolkits.load_tools import load_tools
    from langchain_core.prompts import PromptTemplate
    from langchain_openai import ChatOpenAI

    # ===================== 1. 初始化聊天模型（新版推荐） =====================
    llm = ChatOpenAI(
        base_url=settings.OPENAI_API_BASE,
        api_key=SecretStr(settings.OPENAI_API_KEY),
        model="gpt-4o",  # 可换成 gpt-4o / gpt-4o-mini
        temperature=0,  # 0 = 精准回答
        max_completion_tokens=2048,
    )

    # ===================== 2. 加载工具 =====================
    tools = load_tools(["serpapi"], llm=llm, serpapi_api_key=settings.SERPAPI_API_KEY)

    # 如需数学/代码工具，直接加在这里：
    # tools = load_tools(["serpapi", "llm-math", "python_repl"], llm=llm)

    # ===================== 3. 新版 Agent 创建 =====================
    prompt = PromptTemplate.from_template("""
    Answer the following questions as best you can. You have access to the following tools:

    {tools}

    Use the following format:

    Question: the input question you must answer
    Thought: you should always think about what to do
    Action: the action to take, should be one of [{tool_names}]
    Action Input: the input to the action
    Observation: the result of the action
    Thought: I now know the final answer
    Final Answer: the final answer to the original input question

    Begin!

    Question: {input}
    Thought: {agent_scratchpad}
    """)

    # 创建 agent
    agent = create_react_agent(llm, tools, prompt)

    # 执行器（等价旧版 initialize_agent）
    agent_executor = AgentExecutor(
        agent=agent,
        tools=tools,
        verbose=True,  # 打印思考过程（和旧版一样）
        handle_parsing_errors=True,
    )

    # ===================== 4. 运行 =====================
    result = agent_executor.invoke(
        {"input": "What's the date today? What great events have taken place today in history?"}
    )

    # 输出结果
    print("\n✅ 最终回答：")
    print(result["output"])


def main():
    test_google_search()


if __name__ == "__main__":
    main()
