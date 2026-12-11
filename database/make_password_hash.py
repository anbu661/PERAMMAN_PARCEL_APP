"""Makes a bcrypt hash for the first Admin. Usage: python make_password_hash.py
Needs:  pip install bcrypt   (use the same scheme the backend checks with)."""
import getpass, bcrypt
pw = getpass.getpass("Admin password: ").encode()
print(bcrypt.hashpw(pw, bcrypt.gensalt()).decode())
