# Домашнее задание 6. Статический анализ и CI

- **Публичный репозиторий GitHub:** https://github.com/Chasik8/HSE/tree/master/Testing/6
- **GitHub Actions workflow:** `.github/workflows/static-analysis.yml` (в корне репозитория `Chasik8/HSE`)
- **Успешный прогон CI:** https://github.com/Chasik8/HSE/actions/runs/48731511521
- **Artifact CI (фактическая часть):** `static-analysis-report` (`static-analysis-report.md`)

---

## Сводка результатов (ДО и ПОСЛЕ)

| № | Инструмент | Команда проверки | ДО (исходный архив) | ДО (после фикса `IndentationError`) | ПОСЛЕ (финал, CI) | Код возврата ПОСЛЕ |
|---|---|---|---|---|---|---|
| 1 | `black` | `black --check --diff .` | 7 файлов не отформатированы, 1 ошибка парсинга (`exit=123`) | 8 файлов не отформатированы (`exit=1`) | 17 файлов без изменений (`0` расхождений) | `0` |
| 2 | `flake8` | `flake8 src --extend-ignore=CCR001` | 56 замечаний (включая `E999`, `exit=1`) | 84 замечания (`exit=1`) | 0 замечаний | `0` |
| 3 | `flake8-cognitive-complexity` | `flake8 src --max-cognitive-complexity=7 --select=CCR001` | 4 нарушения (`exit=1`) | 4 нарушения (`exit=1`) | 0 нарушений (все методы <= 7) | `0` |
| 4 | `pyrefly` | `pyrefly check --config pyrefly.toml` | 39 ошибок, 1 предупреждение (`exit=1`) | 18 ошибок, 1 предупреждение (`exit=1`) | 0 ошибок, 0 предупреждений | `0` |
| 5 | `vulture` | `vulture src vulture_whitelist.py` | 38 замечаний + ошибка парсинга (`exit=3`) | 34 замечания (`exit=3`) | 0 замечаний (с `vulture_whitelist.py`) | `0` |
| 6 | `bandit` | `bandit -r src` | 12 замечаний (3 High, 6 Med, 3 Low), 1 файл пропущен (`exit=1`) | 16 замечаний (3 High, 6 Med, 7 Low) (`exit=1`) | 0 замечаний (0 High, 0 Med, 0 Low) | `0` |
| 7 | `pytest` | `pytest -v` | 4 ошибки сбора тестов (`exit=2`) | 57 падений из 69 serverless-тестов (`NameError: random`) | 71 passed (unit + integration + system) | `0` |

**Соблюдение требований задания:**
- В коде и конфигурациях нет директив подавления `# noqa`, `# type: ignore`, `# nosec`.
- В `.github/workflows/static-analysis.yml` нет "зеленых заглушек" (`|| true`, `continue-on-error: true`); каждый шаг выполняется с `set -euo pipefail`.
- Конфигурация `pyrefly.toml` оставлена в исходном виде из архива без изменений.
- Все 6 шагов статического анализа и `pytest` выполняются последовательно и завершаются с кодом возврата `0`. Повторный запуск ранних проверок после правок поздних шагов проходит без ошибок.

---

# Часть 1. Фактическая часть (результаты запуска в GitHub Actions)

## 1.1. Конвейер `.github/workflows/static-analysis.yml`

Workflow расположен в корне репозитория `Chasik8/HSE` по пути `.github/workflows/static-analysis.yml` (с `working-directory: Testing/6`). Он запускается автоматически при событиях `push` и `pull_request` (при изменении файлов в `Testing/6/**` или самого workflow), а также вручную через `workflow_dispatch`.

Этапы выполнения на `ubuntu-latest`:
1. Настройка окружения: Python 3.13 (`actions/setup-python@v5`) и Java 21 Temurin (`actions/setup-java@v4`, требуется для запуска локального Java-сервера `server/HomeTask04Java.jar` в системных тестах `TestServerClientSystem.py`).
2. Установка зависимостей из `requirements.txt` и анализаторов (`black`, `flake8`, `flake8-cognitive-complexity`, `pyrefly`, `types-requests`, `vulture`, `bandit`).
3. Последовательный запуск всех 6 проверок статического анализа и `pytest -v` в заданном порядке с сохранением вывода каждого шага через `tee` при `set -euo pipefail`.
4. Формирование Markdown-отчета `static-analysis-report.md`, публикация его в Job Summary (`$GITHUB_STEP_SUMMARY`) и загрузка как artifact `static-analysis-report` (`actions/upload-artifact@v4`).

## 1.2. Автоматически сформированный отчет GitHub Actions (`static-analysis-report.md`)

Ниже приведено содержимое артефакта `static-analysis-report.md` из успешного прогона GitHub Actions [#48731511521](https://github.com/Chasik8/HSE/actions/runs/48731511521):

- **Repository:** `Chasik8/HSE` (path: `Testing/6`)
- **Commit:** `b4cd14fd1556095a3f7b3fada2ead9ede16a9017`
- **Branch/Ref:** `refs/heads/master`
- **Generated (UTC):** `2026-12-11 06:51:11 UTC`

| # | Tool | Command | Version / Config | Exit Code | Status |
|---|------|---------|------------------|-----------|--------|
| 1 | black | `black --check --diff .` | `black, 26.12.0 (compiled: yes) Python (CPython) 3.13.18` | `0` | PASSED |
| 2 | flake8 | `flake8 src --extend-ignore=CCR001` | `7.5.0 (flake8_cognitive_complexity: 0.1.0, mccabe: 0.7.0, pycodestyle: 2.15.0, pyflakes: 4.1.0) CPython 3.13.18 on Linux` | `0` | PASSED |
| 3 | flake8-cognitive-complexity | `flake8 src --max-cognitive-complexity=7 --select=CCR001` | `max-cognitive-complexity=7 (CCR001)` | `0` | PASSED |
| 4 | pyrefly | `pyrefly check --config pyrefly.toml` | `pyrefly 1.5.3` | `0` | PASSED |
| 5 | vulture | `vulture src vulture_whitelist.py` | `vulture 2.16` | `0` | PASSED |
| 6 | bandit | `bandit -r src` | `bandit 1.9.4 python version = 3.13.18` | `0` | PASSED |
| 7 | pytest | `pytest -v` | `pytest 8.1.1` | `0` | PASSED |

### Шаг 1: `black --check --diff .` (exit code `0`)
```text
All done!
17 files would be left unchanged.
```

### Шаг 2: `flake8 src --extend-ignore=CCR001` (exit code `0`)
```text
(no output, 0 issues found)
```

### Шаг 3: `flake8 src --max-cognitive-complexity=7 --select=CCR001` (exit code `0`)
```text
(no output, 0 issues found)
```

### Шаг 4: `pyrefly check --config pyrefly.toml` (exit code `0`)
```text
INFO Checking project configured at `/home/runner/work/HSE/HSE/Testing/6/pyrefly.toml`
 INFO 0 errors
```

### Шаг 5: `vulture src vulture_whitelist.py` (exit code `0`)
```text
(no output, 0 issues found)
```

### Шаг 6: `bandit -r src` (exit code `0`)
```text
[main]	INFO	profile include tests: None
[main]	INFO	profile exclude tests: None
[main]	INFO	cli include tests: None
[main]	INFO	cli exclude tests: None
[main]	INFO	running on Python 3.13.18
Run started:2026-12-11 06:51:04.539036+00:00

Test results:
	No issues identified.

Code scanned:
	Total lines of code: 662
	Total lines skipped (#nosec): 0
	Total potential issues skipped due to specifically being disabled (e.g., #nosec BXXX): 0

Run metrics:
	Total issues (by severity):
		Undefined: 0
		Low: 0
		Medium: 0
		High: 0
	Total issues (by confidence):
		Undefined: 0
		Low: 0
		Medium: 0
		High: 0
Files skipped (0):
```

### Шаг 7: `pytest -v` (exit code `0`)
```text
============================= test session starts ==============================
platform linux -- Python 3.13.18, pytest-8.1.1, pluggy-1.7.0
rootdir: /home/runner/work/HSE/HSE/Testing/6
configfile: pytest.ini
testpaths: tests
collected 71 items

tests/ru/hse/client/TestServerClientSystem.py::TestServerClientSystem::test_client_register_success PASSED [  1%]
tests/ru/hse/client/TestServerClientSystem.py::TestServerClientSystem::test_client_login_success PASSED [  2%]
tests/ru/hse/client/TestServerlessAccountManagerAuth.py (14 tests) PASSED [ 22%]
tests/ru/hse/client/TestServerlessAccountModuleData.py (17 tests) PASSED [ 46%]
tests/ru/hse/client/TestServerlessClientIntegrationAuth.py (12 tests) PASSED [ 63%]
tests/ru/hse/client/TestServerlessClientIntegrationData.py (26 tests) PASSED [100%]

============================== 71 passed in 6.87s ==============================
```

(Полный построчный вывод всех 71 тестов сохранен в отдельном файле артефакта `static-analysis-report.md`.)

---

# Часть 2. Аналитическая часть

## 2.1. Обоснование настроек и конфигураций инструментов

### 1. Файл `.flake8`
```ini
[flake8]
max-line-length = 88
```
**Зачем нужен:** форматтер `black` по умолчанию использует максимальную длину строки 88 символов, а `flake8` по умолчанию проверяет порог 79 символов (`E501`). Без согласования `max-line-length = 88` шаги `black` и `flake8` конфликтуют: строки длиной от 80 до 88 символов, оформленные `black`, вызывают ошибки `E501` у `flake8`. Никакие правила стиля и ошибок в `.flake8` не отключены. Конфликт `E203` (пробел перед двоеточием в срезе вида `string[ind + 1 :]`) устранен напрямую в коде за счет замены срезов на `string.split("|", 2)`.

### 2. Файл `pyrefly.toml`
Файл оставлен без изменений в точности в том виде, в котором он находится в исходном архиве:
```toml
project-includes = ["src"]
search-path = ["src"]
untyped-def-behavior = "check-and-infer-return-type"

[errors]
bad-index = true
bad-argument-type = true
bad-argument-count = true
bad-override-param-name = true
bad-return = true
missing-attribute = true
```
Чтобы убрать предупреждение `WARN Cannot find type stubs for module requests [untyped-import]`, в окружении CI устанавливается пакет стабов `types-requests`.

### 3. Файл `vulture_whitelist.py`
При проверке только каталога `src/` (без `tests/` и внешнего клиентского кода) `vulture` отмечает публичные точки входа, методы абстрактных интерфейсов и предопределенные константы как неиспользуемые. В `vulture_whitelist.py` добавлены только элементы публичного API:

| Запись в `vulture_whitelist.py` | Файл определения | Обоснование |
|---|---|---|
| `Client` | `src/ru/hse/client/Client.py` | Публичный фасад библиотеки, точка входа для внешних пользователей и тестов |
| `Client.get_account_manager` | `src/ru/hse/client/Client.py` | Специальный метод доступа к `AccountManager` для тестов (помечен комментарием в коде) |
| `IAuthorizationSource.ping`, `ApiClient.ping` | `src/ru/hse/IAuthorizationSource.py`, `src/ru/hse/client/ApiClient.py` | Метод контракта интерфейса `IAuthorizationSource` и его реализация для проверки доступности сервера |
| `OperationResponse.ACCOUNT_MANAGER_RESPONSE`, `NO_USER_INCORRECT_PASSWORD_RESPONSE`, `UNDEFINED_ERROR_RESPONSE`, `SUCCEED_RESPONSE`, `NO_MONEY_RESPONSE`, `ENCODING_ERROR_RESPONSE`, `ALREADY_INITIATED_RESPONSE`, `NULL_ARGUMENT_EXCEPTION` | `src/ru/hse/OperationResponse.py` | Предопределенные статические экземпляры ответов, часть публичного API класса `OperationResponse` |

Весь реальный мертвый код (неиспользуемые импорты, недостижимые ветки, лишние функции) удален из исходного кода, а не добавлен в белый список.

---

## 2.2. Пошаговый разбор замечаний всех 6 анализаторов (ДО и ПОСЛЕ)

### Шаг 1. `black --check --diff`

**Вывод ДО (фрагмент, `exit=123`):**
```text
would reformat src/ru/hse/OperationException.py
would reformat src/ru/hse/IAccountDataSource.py
would reformat src/ru/hse/IAuthorizationSource.py
would reformat src/ru/hse/Account.py
would reformat src/ru/hse/client/Client.py
would reformat src/ru/hse/OperationResponse.py
would reformat src/ru/hse/client/ApiClient.py
error: cannot format src/ru/hse/client/AccountManager.py: cannot use --safe with this file; failed to parse source file AST: unindent does not match any outer indentation level (<unknown>, line 117)

7 files would be reformatted, 3 files would be left unchanged, 1 file would fail to reformat.
```

**Разбор проблем:**
1. **Ошибка отступа в `src/ru/hse/client/AccountManager.py:97`:** объявление `def call_register(self, login: str, password: str) -> OperationResponse:` стояло на нулевом отступе вместо 4 пробелов. Из-за этого последующие методы класса (`call_login`, `call_logout`, `logout`, `register_exception`, `get_exceptions`) давали `IndentationError` на строке 117, что ломало `black`, `flake8`, `vulture`, `bandit` и `pytest`.
2. **Несоответствия форматированию:** отсутствие перевода строки в конце файлов (EOF), смешение одинарных и двойных кавычек, отсутствие завершающих запятых в многострочных структурах, лишние пробелы (`class ApiClient (...)`), избыточные пустые строки и длинные строки.

**Исправление:** восстановлен отступ метода `AccountManager.call_register`, все Python-файлы (`src/`, `tests/`, `vulture_whitelist.py`) отформатированы через `black .`.

**Вывод ПОСЛЕ (`exit=0`):**
```text
All done!
17 files would be left unchanged.
```

---

### Шаг 2. `flake8 src --extend-ignore=CCR001`

**Вывод ДО (исходный архив: 56 замечаний с `E999`; после фикса отступа в `AccountManager.py`: 84 замечания, `exit=1`):**
```text
src/ru/hse/Account.py:1:1: F401 'string' imported but unused
src/ru/hse/Account.py:15:13: F821 undefined name 'random'
src/ru/hse/Account.py:31:80: E501 line too long (81 > 79 characters)
... (еще 8x E501 и W292 в Account.py)
src/ru/hse/IAccountDataSource.py:8:80: E501 line too long (86 > 79 characters)
src/ru/hse/IAccountDataSource.py:12:80: E501 line too long (85 > 79 characters)
src/ru/hse/IAccountDataSource.py:17:13: W292 no newline at end of file
src/ru/hse/IAuthorizationSource.py:21:13: W292 no newline at end of file
src/ru/hse/OperationException.py:9:34: W292 no newline at end of file
src/ru/hse/OperationResponse.py:3:1: F401 'typing.Optional' imported but unused
src/ru/hse/OperationResponse.py:3:1: F401 'typing.Union' imported but unused
src/ru/hse/OperationResponse.py:5:1: F401 'javaobj' imported but unused
src/ru/hse/OperationResponse.py:9:1: F401 'javaobj.v2.transformers.JavaInt' imported but unused
src/ru/hse/OperationResponse.py:69:82: E203 whitespace before ':'
src/ru/hse/OperationResponse.py:130:1: E305 expected 2 blank lines after class or function definition, found 1
... (14x E501 и W292 в OperationResponse.py)
src/ru/hse/client/AccountManager.py:1:1: F401 'atexit' imported but unused
src/ru/hse/client/AccountManager.py:2:1: F401 'threading' imported but unused
src/ru/hse/client/AccountManager.py:4:1: F401 'collections' imported but unused
src/ru/hse/client/AccountManager.py:5:1: F401 'typing.Dict' imported but unused
src/ru/hse/client/AccountManager.py:14:1: F811 redefinition of unused 'Lock' from line 3
src/ru/hse/client/AccountManager.py:88:59: E225 missing whitespace around operator
... (22x E501 в AccountManager.py)
src/ru/hse/client/ApiClient.py:1:1: F401 'contextlib.closing' imported but unused
src/ru/hse/client/ApiClient.py:2:1: F401 'urllib.parse.urlencode' imported but unused
src/ru/hse/client/ApiClient.py:31:16: F821 undefined name 'timeout'
src/ru/hse/client/ApiClient.py:41:5: E303 too many blank lines (2)
src/ru/hse/client/ApiClient.py:95:1: W293 blank line contains whitespace
... (9x E501 и W292 в ApiClient.py)
src/ru/hse/client/Client.py:11:80: E501 line too long (83 > 79 characters)
src/ru/hse/client/Client.py:103:28: W292 no newline at end of file
```

**Разбор и исправления:**
- **`F401` (11 шт.) и `F811` (1 шт.):** удалены неиспользуемые импорты `string` (`Account.py`), `Optional`, `Union`, `javaobj`, `JavaInt` (`OperationResponse.py`), `atexit`, `threading`, `collections`, `Dict` и дублирующийся импорт `Lock` (`AccountManager.py`), `closing`, `urlencode` (`ApiClient.py`).
- **`F821` (`Account.py:15`, `undefined name 'random'`):** приводило к `NameError` при каждом создании `Account` (из-за этого падали 57 тестов). С учетом требования безопасности Bandit `B311` генератор заменен на `secrets.SystemRandom()`.
- **`F821` (`ApiClient.py:31`, `undefined name 'timeout'`):** нерабочий блок `if timeout == -999: import time; time.sleep("5")` (переменная не объявлена, в `sleep` передана строка вместо числа) полностью удален.
- **`E999`, `E203`, `E225`, `E303`, `E305`, `W292`, `W293`, `E501`:** исправлены починкой отступа, рефакторингом `OperationResponse.from_string`, параметром `max-line-length = 88` в `.flake8` и форматированием `black`.

**Вывод ПОСЛЕ (`exit=0`):**
```text
(no output, 0 issues found)
```

---

### Шаг 3. `flake8 src --max-cognitive-complexity=7 --select=CCR001`

**Вывод ДО (`exit=1`):**
```text
src/ru/hse/Account.py:25:5: CCR001 Cognitive complexity is too high (11 > 7)
src/ru/hse/Account.py:49:5: CCR001 Cognitive complexity is too high (8 > 7)
src/ru/hse/Account.py:69:5: CCR001 Cognitive complexity is too high (9 > 7)
src/ru/hse/OperationResponse.py:56:5: CCR001 Cognitive complexity is too high (8 > 7)
```

**Разбор и рефакторинг:**
1. **`Account.withdraw` (11 -> <= 3), `Account.deposit` (8 -> <= 3), `Account.get_balance` (9 -> <= 3):**
   - Все три метода повторяли одинаковые проверки готовности (`storage is None`, `active_session is None`) и длинные цепочки `if/elif` с вложенной проверкой `isinstance(response.body, float)`.
   - Выделен метод `_validate_ready(self) -> Optional[OperationResponse]` для проверки предусловий.
   - Выделен статический метод `_handle_operation_response(response, code_map, float_codes)` с отображением кодов через словарь `dict[int, OperationResponse]` и единой проверкой `float`-значений.
   - Поведение всех трех методов полностью сохранено (включая обработку `NO_MONEY` с балансом в `withdraw` и `INCORRECT_SESSION` в `withdraw` и `get_balance`).
2. **`OperationResponse.from_string` (8 -> 4):**
   - В исходной реализации внутри `try` находилось вложенное условие `ind > -1` и цепочка `if/elif mode == 1/2/3/False` со срезами `string[ind + 1 :]`.
   - Выделен метод класса `_decode_body(cls, mode: int, payload: str) -> Any` со словарем декодеров `{1: ..., 2: cls._response_from_string, 3: cls.from_string}`.
   - Разбор строки переведен на `code_str, mode_str, payload = string.split("|", 2)`, что снизило сложность и заодно убрало `E203`.
3. **Упрощение `AccountManager` и `ApiClient`:**
   - В `AccountManager` выделены методы `_record_response_error` и `_build_account_response`, чтобы убрать дублирование и не превышать порог 7 в `register`, `login` и `logout` после добавления проверок типов.
   - В `ApiClient` выделен общий метод `_post(endpoint, payload)`, убравший 6-кратное повторение `requests.post` и обработки исключений.

**Вывод ПОСЛЕ (`exit=0`):**
```text
(no output, 0 issues found)
```

---

### Шаг 4. `pyrefly check --config pyrefly.toml`

**Вывод ДО (исходный архив: 39 ошибок + 1 предупреждение; после фикса отступа `AccountManager.py`: 18 ошибок + 1 предупреждение, `exit=1`):**
```text
ERROR Could not find name `random` [unknown-name]                      --> src/ru/hse/Account.py:15:13
ERROR Cannot set item in `list[None]` [unsupported-operation]          --> src/ru/hse/Account.py:17:13
ERROR Expected a callable, got `str` [not-callable]                    --> src/ru/hse/OperationResponse.py:103:20
ERROR Instance method `helper_function` must accept self ...           --> src/ru/hse/OperationResponse.py:114:9
ERROR Argument `str | None` is not assignable to `str` (`call_register`) --> src/ru/hse/client/AccountManager.py:52:50
ERROR Expected 1 positional argument, got 2 (`OperationException`)     --> src/ru/hse/client/AccountManager.py:65:106
ERROR Argument `str | None` is not assignable to `str` (`call_login`)  --> src/ru/hse/client/AccountManager.py:80:47
ERROR Expected 1 positional argument, got 2 (`OperationException`)     --> src/ru/hse/client/AccountManager.py:94:106
ERROR Argument `Unknown | None` is not assignable to `int` (`logout`)  --> src/ru/hse/client/AccountManager.py:142:70
ERROR Missing argument `resp` (`OperationException.__init__`)          --> src/ru/hse/client/AccountManager.py:174:63
ERROR Unexpected keyword argument `code` (`OperationException`)        --> src/ru/hse/client/AccountManager.py:174:64
ERROR Unexpected keyword argument `body` (`OperationException`)        --> src/ru/hse/client/AccountManager.py:174:107
WARN  Cannot find type stubs for module `requests` [untyped-import]    --> src/ru/hse/client/ApiClient.py:5:8
ERROR Could not find name `timeout` [unknown-name]                     --> src/ru/hse/client/ApiClient.py:31:16
ERROR Argument `Literal['5']` is not assignable to `SupportsIndex | float` --> src/ru/hse/client/ApiClient.py:33:28
ERROR `ApiClient.deposit` overrides `IAccountDataSource` inconsistently (got `amount`, expected `balance`) --> src/ru/hse/client/ApiClient.py:41:9
ERROR Cannot index into `Collection[OperationException]` [bad-index]   --> src/ru/hse/client/Client.py:23:19
ERROR Cannot index into `Collection[OperationException]` [bad-index]   --> src/ru/hse/client/Client.py:40:19
ERROR Cannot index into `Collection[OperationException]` [bad-index]   --> src/ru/hse/client/Client.py:58:19
INFO 18 errors (1 warning)
```

**Разбор и исправления (все 18 ошибок и 1 предупреждение исправлены без `# type: ignore`):**
1. **`Account.py:15,17` (`unknown-name`, `unsupported-operation`):** `self._private_key = [None] * 256` выводился как `list[None]`, поэтому присвоение `str` считалось ошибкой типа. Заменено на `self._private_key: list[str] = [""] * 256` с заполнением через `secrets.SystemRandom()`. Добавлены аннотации `login: str`, `active_session: Optional[int]` и типов возврата методов (`get_active_session() -> Optional[int]` и др.).
2. **`OperationResponse.py:103` (`not-callable`, реальный runtime-баг):** в `__str__` было `return sb()`, что вызывало `TypeError: 'str' object is not callable` при преобразовании в строку ответа с непустым `body`. Исправлено на `return sb`. Константы `*_RESPONSE` аннотированы через `ClassVar["OperationResponse"]`.
3. **`OperationResponse.py:114` (`bad-function-definition`):** неиспользуемый метод `def helper_function():` без параметра `self` и с недостижимым `print` удален как мертвый код.
4. **`AccountManager.py:52,80` (`bad-argument-type`):** `get_encoded_password` возвращает `Optional[str]`, а `call_register` и `call_login` принимают `str`. Добавлена явная проверка `if hashed is None:` с регистрацией `OperationResponse.ENCODING_ERROR`, которая сужает тип до `str`.
5. **`AccountManager.py:65,94,174` (`bad-argument-count`, `missing-argument`, `unexpected-keyword`, 3 реальных runtime-бага):** `OperationException(resp)` принимает один объект `OperationResponse`, а в ветках `case _:` передавались аргументы напрямую (`OperationException(OperationResponse.INCORRECT_RESPONSE, response)` и `OperationException(code=..., body=response)`), что приводило бы к `TypeError` в runtime. Исправлено оборачиванием в `OperationResponse(code=OperationResponse.INCORRECT_RESPONSE, body=response)` в `_record_response_error`.
6. **`AccountManager.py:142` (`bad-argument-type`):** `account.get_active_session()` имеет тип `Optional[int]`. Результат сохраняется в локальную переменную `active_session` с проверкой `if active_session is None:`, что сужает тип до `int` перед вызовом `self.server_auth_data.logout(...)`.
7. **`ApiClient.py:31,33` (`unknown-name`, `bad-argument-type`):** удален нерабочий блок `if timeout == -999: time.sleep("5")`.
8. **`ApiClient.py:41` (`bad-override-param-name`):** параметр `amount` переименован в `balance` в методе `deposit(self, login: str, session: int, balance: float) -> OperationResponse` для соответствия интерфейсу `IAccountDataSource.deposit` (ключ `"amount"` в JSON-теле сохранен).
9. **`Client.py:23,40,58` (`bad-index`):** метод `AccountManager.get_exceptions()` возвращал `list(self.exceptions_list)`, но был аннотирован как `Collection[OperationException]`, у которого нет `__getitem__` для среза `[size:]`. Возвращаемый тип уточнен до `list[OperationException]`.
10. **`ApiClient.py:5` (`untyped-import`):** установлен пакет `types-requests`.

**Вывод ПОСЛЕ (`exit=0`):**
```text
 INFO Checking project configured at `.../pyrefly.toml`
 INFO 0 errors
```

---

### Шаг 5. `vulture src`

**Вывод ДО (после фикса индентации: 34 замечания, `exit=3`):**
```text
src/ru/hse/Account.py:60: unreachable code after 'return' (100% confidence)
src/ru/hse/client/AccountManager.py:1: unused import 'atexit' (90% confidence)
src/ru/hse/client/AccountManager.py:5: unused import 'Dict' (90% confidence)
src/ru/hse/client/ApiClient.py:1: unused import 'closing' (90% confidence)
src/ru/hse/client/ApiClient.py:2: unused import 'urlencode' (90% confidence)
src/ru/hse/client/ApiClient.py:93: unused method 'ping_server' (60% confidence)
src/ru/hse/client/ApiClient.py:96: unused method 'ping' (60% confidence)
src/ru/hse/client/ApiClient.py:96: unused variable 'retry_count' (100% confidence)
src/ru/hse/client/Client.py:7: unused class 'Client' (60% confidence)
src/ru/hse/client/Client.py:16: unused method 'get_account_manager' (60% confidence)
src/ru/hse/IAuthorizationSource.py:19: unused method 'ping' (60% confidence)
src/ru/hse/IAuthorizationSource.py:20: unused variable 'retry_count' (100% confidence)
src/ru/hse/OperationResponse.py:3: unused import 'Union' (90% confidence)
src/ru/hse/OperationResponse.py:5: unused import 'javaobj' (90% confidence)
src/ru/hse/OperationResponse.py:9: unused import 'JavaInt' (90% confidence)
src/ru/hse/OperationResponse.py:28-37 & 130-139: 8x unused variable / attribute (*_RESPONSE, NULL_ARGUMENT_EXCEPTION) (60%)
src/ru/hse/OperationResponse.py:70: unsatisfiable 'if' condition (100% confidence)
src/ru/hse/OperationResponse.py:114: unused function 'helper_function' (60% confidence)
src/ru/hse/OperationResponse.py:117: unreachable code after 'return' (100% confidence)
```

**Разбор и исправления:**
- **Очевидный мертвый код (удален из `src/`):**
  - `Account.py:60`: недостижимый `return 42` после `return OperationResponse.NOT_LOGGED_RESPONSE`.
  - `OperationResponse.py:70-71`: невыполнимая ветка `elif False: return 42`.
  - `OperationResponse.py:114-117`: неиспользуемая функция `helper_function` с недостижимым `print(...)` после `return`.
  - `ApiClient.py:93-94`: неиспользуемый метод `ping_server` (отсутствует в `IAuthorizationSource`, использует некорректный флаг `-1` и `shell=True`).
  - 7 неиспользуемых импортов (`atexit`, `Dict`, `closing`, `urlencode`, `Union`, `javaobj`, `JavaInt`).
- **Использование параметра `retry_count`:** ранее в `ApiClient.ping` параметр `retry_count` не использовался. После переписывания метода он задает число попыток подключения (`range(max(1, retry_count))`), поэтому замечание пропало и для `ApiClient.py`, и для `IAuthorizationSource.py`.
- **Публичный API и интерфейсы:** `Client`, `Client.get_account_manager`, `IAuthorizationSource.ping`, `ApiClient.ping` и 8 статических констант `OperationResponse` вынесены в `vulture_whitelist.py` (см. раздел 2.1).

**Вывод ПОСЛЕ (`vulture src vulture_whitelist.py`, `exit=0`):**
```text
(no output, 0 issues found)
```

---

### Шаг 6. `bandit -r src` (без фильтрации по уровню)

**Вывод ДО (после фикса отступа `AccountManager.py`: 16 замечаний - 3 High, 6 Medium, 7 Low, `exit=1`):**

| Код Bandit | Severity | Файл и строка | Описание проблемы | Исправление (без `# nosec`) |
|---|---|---|---|---|
| `B311` (CWE-330) | Low | `Account.py:15` | `random.Random(hash(login))`: некриптографический PRNG для `_private_key` | Заменено на `secrets.SystemRandom()` из модуля `secrets` |
| `B403` (CWE-502) | Low | `OperationResponse.py:2` | `import pickle`: небезопасная сериализация (`pickle.dumps`) | Удален `import pickle`; `_response_to_string` переведен на `json.dumps(obj, default=str).encode("utf-8")` |
| `B107` (CWE-259) | Low | `AccountManager.py:29` | `password: str = ""`: строковое значение по умолчанию у параметра `password` | Заменено на `password: Optional[str] = None` (при пустом или отсутствующем пароле по-прежнему возвращается `None`) |
| `B101` (CWE-703) | Low | `AccountManager.py:98, 118, 139` (3 шт.) | `assert self.server_auth_data is not None`: `assert` отключается при `python -O` | Заменено на явную проверку `if self.server_auth_data is None: return OperationResponse.CONNECTION_ERROR_RESPONSE` |
| `B404` (CWE-78) | Low | `ApiClient.py:4` | `import subprocess` | Импорт `subprocess` полностью удален после отказа от системной команды `ping` |
| `B602` (CWE-78) | **High** | `ApiClient.py:94, 97` (2 шт.) | `subprocess.Popen(f"ping ... {host}", shell=True)`: уязвимость OS Command Injection | Удален мертвый метод `ping_server`; `ping(host, retry_count)` переписан на чистом Python через `urllib.parse.urlparse` и `socket.create_connection((target_host, target_port), timeout=self.timeout)` |
| `B501` (CWE-295) | **High** | `ApiClient.py:53` | `requests.post(..., verify=False)` в `deposit`: отключение проверки TLS-сертификатов | Удален параметр `verify=False` (работает проверка сертификатов по умолчанию `verify=True`) |
| `B113` (CWE-400) | **Medium** | `ApiClient.py:25, 49, 69, 81, 105, 125` (6 шт.) | Вызовы `requests.post(...)` без `timeout` (риск зависания запроса) | Выделен общий метод `_post`, передающий `timeout=self.timeout` (`DEFAULT_TIMEOUT = 10.0`) во все HTTP-запросы |

**Вывод ПОСЛЕ (`bandit -r src`, `exit=0`):**
```text
Test results:
	No issues identified.
Run metrics:
	Total issues (by severity): Undefined: 0, Low: 0, Medium: 0, High: 0
	Total lines skipped (#nosec): 0
```

---

## 2.3. Дефекты, выявленные при запуске `pytest` и CI

При проверке системных тестов на чистом окружении (без ранее созданных файлов БД, как в GitHub Actions) проявились еще два бага:

1. **Отклонение `session_id == 0` при первой регистрации (`AccountManager.py`, `TestServerClientSystem.py`):**
   - В `server/HomeTask04Java.jar` таблица сессий HSQLDB создается с `ID BIGINT GENERATED BY DEFAULT AS IDENTITY(START WITH 0)`. При первом запуске на пустой БД сервер возвращает `session_id = 0`.
   - В исходном коде `AccountManager.call_register` проверял `if answer and isinstance(answer, int):`, `AccountManager.call_logout` проверял `if not account.get_active_session():`, а `TestServerClientSystem.py` проверял `assert account.active_session`. Поскольку `bool(0)` равно `False`, первая регистрация завершалась ошибкой `INCORRECT RESPONCE[SUCCEED[0]]`.
   - **Исправление:** проверка заменена на `isinstance(answer, int) and not isinstance(answer, bool)` в `AccountManager._build_account_response`, `if active_session is None:` в `AccountManager.call_logout`, и `assert account.active_session is not None` в `TestServerClientSystem.py`.

2. **Состояние гонки при запуске Java-сервера в `TestServerClientSystem.py`:**
   - Инспекция байткода `ru.hse.server.ApiServer` (`javap -c`) показала, что конструктор сначала запускает Jetty на порту 7000 (`Javalin.create(...).start(7000)`), и только потом регистрирует обработчики маршрутов (`/`, `/register`, `/login`, `/account/logout`, `/account/withdraw`, `/account/deposit`, `/account/balance`).
   - Исходная функция `_wait_port` ждала только открытия TCP-порта 7000. На раннере GitHub Actions тест успевал отправить `POST /register` до регистрации маршрута и получал `404 Not Found`.
   - **Исправление:** в `_wait_port` добавлена проверка того, что последний регистрируемый маршрут `POST /account/balance` перестал отвечать `404`. После этого системные тесты проходят стабильно на каждом прогоне CI.

---

## 2.4. Сводная таблица изменений по файлам

| Файл | Выполненные изменения |
|---|---|
| `src/ru/hse/Account.py` | Удален `import string`; `random.Random` заменен на `secrets.SystemRandom()`; добавлены типы (`list[str]`, `Optional[int]`); удален недостижимый `return 42`; выделены `_validate_ready` и `_handle_operation_response` (снижение когнитивной сложности с 11/8/9 до <= 3) |
| `src/ru/hse/OperationResponse.py` | Удалены неиспользуемые импорты (`Optional`, `Union`, `javaobj`, `JavaInt`) и `pickle`; `pickle.dumps` заменен на `json.dumps`; исправлен баг `return sb()` -> `return sb`; удалены мертвые ветки `elif False: return 42` и `helper_function`; выделен `_decode_body` и разбор через `split("\|", 2)` (сложность с 8 до 4); константы аннотированы `ClassVar` |
| `src/ru/hse/client/AccountManager.py` | Исправлен `IndentationError` у `call_register`; удалены лишние и дублирующиеся импорты; `password: str = ""` -> `Optional[str] = None`; 3 `assert` заменены на проверки `is None`; исправлены 3 бага вызова `OperationException(...)` без `OperationResponse`; добавлено сужение типов для `hashed` и `active_session`; исправлена обработка `session_id == 0`; тип `get_exceptions()` уточнен до `list[OperationException]` |
| `src/ru/hse/client/ApiClient.py` | Удалены неиспользуемые импорты (`closing`, `urlencode`, `subprocess`), нерабочий блок `if timeout == -999` и мертвый метод `ping_server`; выделен `_post` с `timeout=self.timeout` и `verify=True`; исправлено имя параметра `deposit(..., balance)`; переписан `ping(host, retry_count)` через `socket.create_connection` без `shell=True` |
| `src/ru/hse/client/Client.py` | Форматирование `black` (ошибки `bad-index` ушли после уточнения типа `AccountManager.get_exceptions`) |
| `src/ru/hse/IAccountDataSource.py`, `IAuthorizationSource.py`, `OperationException.py` | Форматирование `black` (добавлены завершающие переводы строк EOF) |
| `tests/ru/hse/client/TestServerClientSystem.py` | Исправлена проверка `account.active_session is not None`, устранена гонка старта Javalin в `_wait_port`, форматирование `black` |
| Остальные файлы в `tests/` | Форматирование `black` без изменения логики тестов |
| `.flake8`, `vulture_whitelist.py`, `.github/workflows/static-analysis.yml`, `.gitignore`, `README.md` | Добавлены конфигурации анализаторов и CI workflow |

---

## 2.5. Анализ каталога `tests/` инструментами `vulture` и `bandit`

Дополнительно выполнен анализ каталога `tests/` инструментами `vulture` и `bandit` для разделения реального мертвого кода и ложных срабатываний.

### 2.5.1. Анализ `vulture tests` (117 замечаний)

**Сводка вывода `vulture tests`:**
```text
78  unused attribute 'return_value' (60% confidence)
28  unused variable 'encoded_password' (60% confidence)
 5  unused attribute 'side_effect' (60% confidence)
 3  unused variable 'encodedIncorrect' (60% confidence)
 1  unused variable 'manager' (60% confidence)
 1  unused method 'server_for_tests' (60% confidence)
 1  unused attribute 'activeSession' (60% confidence)
```

**Классификация замечаний:**

1. **Ложные срабатывания (84 из 117, 71.8%):**
   - `unused attribute 'return_value'` (78 шт., во всех serverless-тестах): атрибут моков `unittest.mock.Mock`, создаваемых через `mock.create_autospec(...)`. В тесте есть только присваивание (`self.auth_source.login.return_value = ...`), а чтение происходит динамически внутри `Mock.__call__`, чего статический AST-анализ `vulture` не видит.
   - `unused attribute 'side_effect'` (5 шт., `TestServerlessAccountManagerAuth.py`, `TestServerlessClientIntegrationAuth.py`, `TestServerlessClientIntegrationData.py`): аналогично, настройка последовательности ответов `unittest.mock.Mock`.
   - `unused method 'server_for_tests'` (1 шт., `TestServerClientSystem.py`): фикстура `@pytest.fixture(scope="module", autouse=True)`. Запускается автоматически фреймворком `pytest` по декоратору, прямых вызовов в коде нет.

2. **Реальный мертвый код и скрытый баг в тестах (33 из 117, 28.2%):**
   - `unused variable 'encoded_password'` (28 шт.) и `unused variable 'encodedIncorrect'` (3 шт.): остатки переноса тестов с Java (где в Mockito хеш пароля передавался в `when(authSource.login(login, encodedPassword))`). В Python-тестах `return_value` задается без привязки к аргументам, поэтому эти переменные нигде не читаются.
   - `unused variable 'manager'` (1 шт., `TestServerlessAccountManagerAuth.py`, `test_account_manager_init_null_argument_first`): локальная переменная `manager = None` объявляется в `# arrange`, но нигде дальше не используется (как и соседняя локальная переменная `data_source = "some_data_source"`).
   - `unused attribute 'activeSession'` (1 шт., `TestServerlessClientIntegrationAuth.py`, `test_client_logout_not_logged_local`): реальная опечатка при переносе с Java. Вместо `a.active_session = session_id` записано `a.activeSession = session_id`. В Python создается лишний динамический атрибут `activeSession`, а `a.active_session` остается `None`. Тест проходит только потому, что `AccountManager.logout` сначала проверяет наличие аккаунта в `self.active_accounts` и возвращает `NOT_LOGGED` до обращения к `active_session`.

### 2.5.2. Анализ `bandit -r tests` (182 замечания, все уровня Low)

**Сводка вывода `bandit -r tests`:**
```text
142  B101:assert_used                          (Severity: Low, Confidence: High)
 33  B105:hardcoded_password_string            (Severity: Low, Confidence: Medium)
  2  B311:blacklist (random.randint)           (Severity: Low, Confidence: High)
  2  B110:try_except_pass                      (Severity: Low, Confidence: High)
  1  B404:blacklist (import subprocess)        (Severity: Low, Confidence: High)
  1  B603:subprocess_without_shell_equals_true (Severity: Low, Confidence: High)
  1  B607:start_process_with_partial_path      (Severity: Low, Confidence: High)
---------------------------------------------------------------------------------
Total issues: Low: 182, Medium: 0, High: 0
```

**Разбор и обоснование ложных срабатываний в тестах:**
- **`B101: assert_used` (142 шт.):** ложное срабатывание для `pytest`. В production-коде `assert` не рекомендуется, так как отключается флагом `python -O`, но в `pytest` оператор `assert` является основным штатным механизмом проверок.
- **`B105: hardcoded_password_string` (33 шт.):** ложное срабатывание на фиктивных строках `"somePassword"` и `"wrongPassword"`, используемых в моках и локальном тестовом сервере. Это не реальные секреты.
- **`B311: blacklist` (`randint(0, 2000)` в `TestServerClientSystem.py`, 2 шт.):** ложное срабатывание. Случайное число используется только для генерации суффикса тестового логина (`loginRegisterCorrect_<N>`), криптографическая стойкость здесь не требуется.
- **`B404`, `B603`, `B607` (`Popen(["java", "-jar", jar_path.name], ...)` в `TestServerClientSystem.py`, по 1 шт.):** штатный запуск локального тестового Java-сервера `HomeTask04Java.jar`. Аргументы передаются списком при `shell=False`, внешнего пользовательского ввода нет (риск Command Injection отсутствует). Запуск `"java"` из `PATH` (`B607`) нужен для работы на разных машинах и в CI (`actions/setup-java`).
- **`B110: try_except_pass` (`TestServerClientSystem.py`, 2 шт.):** используется в teardown фикстуры `server_for_tests` при отправке `"stop\n"` и принудительном `process.kill()`. Это корректный best-effort cleanup, чтобы ошибка при остановке уже завершившегося процесса не ломала результат теста.
