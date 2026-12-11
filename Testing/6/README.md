# Домашнее задание 6. Статический анализ и CI

Клиент для сервиса управления банковскими счетами с настроенным конвейером статического анализа и автотестов в GitHub Actions.

## Проверки в CI

Файл workflow: `.github/workflows/static-analysis.yml` (в корне репозитория `HSE`).
Запускается на `push` и `pull_request` при изменениях в `Testing/6/` или в самом workflow.

Порядок шагов (без подавления ошибок):

1. `black --check --diff .` (проверка форматирования)
2. `flake8 src --extend-ignore=CCR001` (стиль и базовые ошибки)
3. `flake8 src --max-cognitive-complexity=7 --select=CCR001` (когнитивная сложность)
4. `pyrefly check --config pyrefly.toml` (статический анализ типов)
5. `vulture src vulture_whitelist.py` (поиск мертвого кода с белым списком публичного API)
6. `bandit -r src` (анализ безопасности без фильтрации по уровню)
7. `pytest -v` (unit, интеграционные и системные тесты)

После успешного прохождения всех шагов формируется отчет `static-analysis-report.md`, публикуется в Job Summary и загружается как artifact `static-analysis-report`.

## Локальный запуск

```bash
pip install -r requirements.txt
pip install black flake8 flake8-cognitive-complexity pyrefly types-requests vulture bandit

black --check --diff .
flake8 src --extend-ignore=CCR001
flake8 src --max-cognitive-complexity=7 --select=CCR001
pyrefly check --config pyrefly.toml
vulture src vulture_whitelist.py
bandit -r src
pytest -v
```
