# Карта проекта
- Вход: `cj_live_path.rb`, модуль `CJLivePath`, меню «CJ — Живая 3D-линия». `finish` вызывает `store_axis`.
- `interaction.rb`, `mouse_controls.rb`, `segment_edit.rb`, `gizmo.rb` — жесты, узлы, сегменты и высоты.
- `road_width.rb` — полоса; `diagnostics.rb` загружает `inner_join.rb` для внутренних стыков.
- `axis_store.rb` — данные группы; `axis_entry.rb` — повторный вход в редактор.
- `tests/` — проверки для SketchUp. `fixture.rb` и `interaction_fixture.rb` — ранние сценарии. Для них нужны отдельная модель live_path_test.skp, CJ_WORK_PID (PID рабочего SketchUp) и CJ_LIVE_PATH_TEST (существующая папка результатов). Актуальный жест вставки узла проверяет segment_fixture.rb.
