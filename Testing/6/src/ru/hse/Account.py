import secrets
from typing import Optional

from ru.hse.IAccountDataSource import IAccountDataSource
from ru.hse.OperationResponse import OperationResponse


class Account:
    def __init__(self, login: str) -> None:
        self.storage: Optional[IAccountDataSource] = None
        self.login: str = login
        self._private_key: list[str] = [""] * 256
        self.active_session: Optional[int] = None

        sys_rand = secrets.SystemRandom()
        for i in range(len(self._private_key)):
            self._private_key[i] = f"{sys_rand.getrandbits(64)} {sys_rand.random()}"

    def get_login(self) -> str:
        return self.login

    def get_active_session(self) -> Optional[int]:
        return self.active_session

    def _validate_ready(self) -> Optional[OperationResponse]:
        if self.storage is None:
            return OperationResponse.CONNECTION_ERROR_RESPONSE
        if self.active_session is None:
            return OperationResponse.NOT_LOGGED_RESPONSE
        return None

    @staticmethod
    def _handle_operation_response(
        response: OperationResponse,
        code_map: dict[int, OperationResponse],
        float_codes: tuple[int, ...],
    ) -> OperationResponse:
        if response.code in code_map:
            return code_map[response.code]
        if response.code == OperationResponse.UNDEFINED_ERROR:
            return response
        if response.code in float_codes and isinstance(response.body, float):
            return OperationResponse(response.code, response.body)
        return OperationResponse(OperationResponse.INCORRECT_RESPONSE, response)

    def withdraw(self, amount: float) -> OperationResponse:
        error = self._validate_ready()
        if error is not None:
            return error
        if self.storage is None or self.active_session is None:
            return OperationResponse.CONNECTION_ERROR_RESPONSE

        response = self.storage.withdraw(self.login, self.active_session, amount)
        code_map = {
            OperationResponse.CONNECTION_ERROR: (
                OperationResponse.CONNECTION_ERROR_RESPONSE
            ),
            OperationResponse.INCORRECT_SESSION: (
                OperationResponse.INCORRECT_SESSION_RESPONSE
            ),
            OperationResponse.NOT_LOGGED: OperationResponse.NOT_LOGGED_RESPONSE,
        }
        return self._handle_operation_response(
            response,
            code_map,
            (OperationResponse.SUCCEED, OperationResponse.NO_MONEY),
        )

    def deposit(self, amount: float) -> OperationResponse:
        error = self._validate_ready()
        if error is not None:
            return error
        if self.storage is None or self.active_session is None:
            return OperationResponse.CONNECTION_ERROR_RESPONSE

        response = self.storage.deposit(self.login, self.active_session, amount)
        code_map = {
            OperationResponse.CONNECTION_ERROR: (
                OperationResponse.CONNECTION_ERROR_RESPONSE
            ),
            OperationResponse.NOT_LOGGED: OperationResponse.NOT_LOGGED_RESPONSE,
        }
        return self._handle_operation_response(
            response,
            code_map,
            (OperationResponse.SUCCEED,),
        )

    def get_balance(self) -> OperationResponse:
        error = self._validate_ready()
        if error is not None:
            return error
        if self.storage is None or self.active_session is None:
            return OperationResponse.CONNECTION_ERROR_RESPONSE

        response = self.storage.get_balance(self.login, self.active_session)
        code_map = {
            OperationResponse.CONNECTION_ERROR: (
                OperationResponse.CONNECTION_ERROR_RESPONSE
            ),
            OperationResponse.NOT_LOGGED: OperationResponse.NOT_LOGGED_RESPONSE,
            OperationResponse.INCORRECT_SESSION: OperationResponse(
                OperationResponse.INCORRECT_SESSION
            ),
        }
        return self._handle_operation_response(
            response,
            code_map,
            (OperationResponse.SUCCEED,),
        )

    def init_data_storage(self, accounts_data: Optional[IAccountDataSource]) -> None:
        self.storage = accounts_data
