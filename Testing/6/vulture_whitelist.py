"""Vulture whitelist for public API entry points, interfaces, and constants.

Each entry here is intentionally preserved as part of the public library API or
interface contract, and therefore is not dead code even though it is not called
internally within ``src/``.
"""

from ru.hse.client.ApiClient import ApiClient
from ru.hse.client.Client import Client
from ru.hse.IAuthorizationSource import IAuthorizationSource
from ru.hse.OperationResponse import OperationResponse

# Public library entry point and its test-only accessor
_ = Client
_ = Client.get_account_manager

# Interface method for server health checks and its ApiClient implementation
_ = IAuthorizationSource.ping
_ = ApiClient.ping

# Public predefined singleton OperationResponse constants
_ = OperationResponse.ACCOUNT_MANAGER_RESPONSE
_ = OperationResponse.NO_USER_INCORRECT_PASSWORD_RESPONSE
_ = OperationResponse.UNDEFINED_ERROR_RESPONSE
_ = OperationResponse.SUCCEED_RESPONSE
_ = OperationResponse.NO_MONEY_RESPONSE
_ = OperationResponse.ENCODING_ERROR_RESPONSE
_ = OperationResponse.ALREADY_INITIATED_RESPONSE
_ = OperationResponse.NULL_ARGUMENT_EXCEPTION
