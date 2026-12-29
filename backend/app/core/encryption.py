from cryptography.fernet import Fernet, InvalidToken

from .config import settings


class ProfileEncryptionError(Exception):
    pass


class ProfileEncryptionUnavailable(ProfileEncryptionError):
    pass


class ProfileDataIntegrityError(ProfileEncryptionError):
    pass


def _profile_fernet() -> Fernet:
    if not settings.profile_encryption_key:
        raise ProfileEncryptionUnavailable("PROFILE_ENCRYPTION_KEY is not configured")
    try:
        return Fernet(settings.profile_encryption_key.encode("ascii"))
    except (UnicodeEncodeError, ValueError) as exc:
        raise ProfileEncryptionUnavailable("PROFILE_ENCRYPTION_KEY is invalid") from exc


def encrypt_profile_name(value: str | None) -> str | None:
    if value is None:
        return None
    return _profile_fernet().encrypt(value.encode("utf-8")).decode("ascii")


def decrypt_profile_name(value: str | None) -> str | None:
    if value is None:
        return None
    try:
        return _profile_fernet().decrypt(value.encode("ascii")).decode("utf-8")
    except (InvalidToken, UnicodeEncodeError, UnicodeDecodeError) as exc:
        raise ProfileDataIntegrityError("Encrypted profile name cannot be read") from exc
