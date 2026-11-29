from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()
client = OpenAI()

MODEL = "gpt-6-luna"

response = client.responses.create(
    model=MODEL,
    input="Translate to English: Produto entregue no prazo e em perfeito estado, recomendo o vendedor.",
)

print("Answer:", response.output_text)
print("Tokens used:", response.usage)