import os
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization

KEY_DIR = os.path.join(os.path.expanduser("~"), ".snowflake")
KEY_PATH = os.path.join(KEY_DIR, "olist_dbt_key.p8")

os.makedirs(KEY_DIR, exist_ok=True)

if os.path.exists(KEY_PATH):
    raise SystemExit(f"A key already exists at {KEY_PATH}. Stopping so it is not overwritten.")

# 1. Generate a 2048-bit RSA key pair
private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

# 2. Save the private key in PKCS#8 format (the format Snowflake requires)
private_pem = private_key.private_bytes(
    encoding=serialization.Encoding.PEM,
    format=serialization.PrivateFormat.PKCS8,
    encryption_algorithm=serialization.NoEncryption(),
)
with open(KEY_PATH, "wb") as f:
    f.write(private_pem)

# 3. Build the public key text for Snowflake
public_pem = private_key.public_key().public_bytes(
    encoding=serialization.Encoding.PEM,
    format=serialization.PublicFormat.SubjectPublicKeyInfo,
).decode()
# Snowflake wants the key body only: no BEGIN/END lines and no line breaks
public_body = "".join(public_pem.strip().splitlines()[1:-1])

print("Private key saved to:", KEY_PATH)
print("Public key (paste this into Snowflake):")
print(public_body)