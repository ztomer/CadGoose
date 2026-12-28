# The test targets, split out of CMakeLists.txt to keep it under the house line cap.
# include() does not change CMAKE_CURRENT_SOURCE_DIR, so every relative path and
# ${CMAKE_CURRENT_SOURCE_DIR} below still means the repository root.

# =========================================================
# Unit Tests (macOS only — behaviors have CoreGraphics deps)
# =========================================================
if(APPLE)
    enable_language(CXX)
    find_package(GTest REQUIRED)
    
    # Cross-platform test sources
    
    
# Test sources listed explicitly (no set()-and-splat): the house test
    # registration gate reads only what an add_executable/add_test block
    # names, so a variable indirection would hide every file from it.
    add_executable(CadGooseTests
        tests/test_main.cpp
        tests/cwd_leak_guard.cpp
        tests/test_rng_seed.cpp
        tests/global_state_reset.cpp
        tests/common/test_global_state_reset.cpp
        tests/common/test_cwd_leak_guard.cpp
        tests/common/test_rng_seed_listener.cpp
        src/common/crash_logger.mm
        tests/test_goose_behavior.cpp
        tests/test_goose_integration.cpp
        tests/test_goose_world_forces.cpp
        tests/test_goose_physics.cpp
        tests/test_goose_behaviors.cpp
        tests/common/test_goose_behaviors_internal.cpp
        tests/test_soak.cpp
        tests/common/test_behavior_helpers.cpp
        tests/common/test_behavior_manager.cpp
        tests/common/test_behavior_states.cpp
        tests/common/test_behavior_typed.cpp
        tests/common/test_behavior_interaction.cpp
        tests/common/test_behavior_registry.cpp
        tests/common/test_behavior_exception.cpp
        tests/common/test_behavior_ball.cpp
        tests/common/test_behavior_breadcrumbs.cpp
        tests/common/test_world_things.mm
        tests/common/test_behavior_core.cpp
        tests/common/test_behavior_physics.cpp
        tests/common/test_leafpile_scaling.cpp
        tests/common/test_leafpile_actor.mm
        tests/common/test_accept_loop.cpp
        tests/common/test_goose_tick.cpp
        tests/common/test_footprint_registration.cpp
        tests/common/test_behavior_toggle.cpp
        tests/common/test_pomodoro_quiet.cpp
        tests/common/test_goose_sync.cpp
        tests/common/test_behavior_hats.cpp
        tests/common/test_timer.cpp
        tests/common/test_behaviors_fun.cpp
        tests/common/test_behaviors_pomodoro_portal.cpp
        tests/common/test_behaviors_visual.cpp
        tests/common/test_behaviors_control.cpp
        tests/common/test_behaviors_registry_ai.cpp
        tests/common/test_hotkey.cpp
        tests/common/test_event_bus.cpp
        tests/common/test_mcp_protocol.cpp
        tests/common/test_mcp_config.cpp
        tests/common/test_mcp_resources.cpp
        tests/common/test_mcp_json_rpc.cpp
        tests/common/test_ring_buffer.cpp
        tests/common/test_random.cpp
        tests/common/test_coordinate.cpp
        tests/common/test_mcp_integration.cpp
        tests/common/test_ai_tokens.cpp
        tests/common/test_ai_routing.cpp
        tests/common/test_ai_bridge.cpp
        tests/common/test_ai_interfaces.cpp
        tests/common/test_window_interfaces.cpp
        tests/common/test_config_registry.cpp
        tests/common/test_config_get_set.cpp
        tests/common/test_config_path.cpp
        tests/common/test_config_migration.cpp
        tests/common/test_crash_logger.cpp
        tests/common/test_config_load_save.cpp
        tests/common/test_config_startup.cpp
        tests/common/test_config_schema.cpp
        tests/common/test_trail_analysis.cpp
        tests/common/test_config_themes.cpp
        tests/common/test_actor.cpp
        tests/common/test_config_toggles.cpp
        tests/common/test_dropped_item_hit.cpp
        tests/common/test_ai_text_meme.cpp
        tests/common/test_regression_portal_leaves_honk.cpp
        tests/common/test_actor_manager.cpp
        tests/common/test_app_actions.cpp
        tests/common/test_app_cli.cpp
        tests/common/test_behavior_sim.cpp
        tests/common/test_cursor_backend.cpp
        tests/common/test_items.cpp
        tests/common/test_log.cpp
        tests/common/test_tick_manager_logic.cpp
        tests/common/test_audio.cpp
        tests/common/test_asset_manager.cpp
        tests/common/test_math.cpp
        tests/common/test_world.cpp
        tests/common/test_baby_stalin_spawn.mm
        tests/common/test_mcp_server.cpp
        tests/common/test_mcp_http_server.cpp
        tests/common/platform_input_mock.cpp
        src/common/app_actions.cpp
        src/common/app_cli.cpp
        src/common/behavior.cpp
        src/common/log.cpp
        src/common/config.cpp
        src/common/config_migration.cpp
        src/common/config_helpers.h
        src/common/config_load.cpp
        src/common/config_registry_generated.cpp
        src/common/config_registry_behaviors.cpp
        src/common/config_registry_render.cpp
        src/common/config_registry_ai.cpp
        src/common/config_save.cpp
        src/common/config_string.cpp
        src/common/cursor_backend.cpp
        src/common/goose.cpp
        src/common/goose_activity.cpp
        src/common/goose_rig.cpp
        src/common/goose_forces.cpp
        src/common/goose_behaviors_internal.cpp
        src/common/goose_behaviors_wander.cpp
        src/common/goose_behaviors_fetch.cpp
        src/common/goose_behaviors_interact.cpp
        src/common/items.cpp
        src/common/item_window_logic.cpp
        src/common/effect_window_logic.cpp
        src/common/tick_manager_logic.cpp
        src/common/actor.cpp
        src/common/actor.mm
        src/common/actor_ball.mm
        src/common/actor_toy.mm
        src/common/actor_flower.mm
        src/common/actor_jail.mm
        src/common/actor_portal.mm
        src/common/actor_breadcrumb.mm
        src/common/actor_leafpile.mm
        src/common/actor_dropped_item.mm
        src/common/baby_stalin_actor.mm
        src/common/world.cpp
        src/common/behaviors/behavior_honcker.cpp
        src/common/behaviors/behavior_rainbow.cpp
        src/common/behaviors/behavior_health.cpp
        src/common/behaviors/behavior_pomodoro.cpp
        src/common/behaviors/behavior_ball.mm
        src/common/behaviors/behavior_breadcrumbs.cpp
        src/common/behaviors/behavior_anger.cpp
        src/common/behaviors/behavior_hats.cpp
        src/common/behaviors/behavior_acid.cpp
        src/common/behaviors/behavior_drag.cpp
        src/common/behaviors/behavior_jail.cpp
        src/common/behaviors/behavior_portal.cpp
        src/common/behaviors/behavior_interactive_drops.cpp
        src/common/behaviors/behavior_toys.cpp
        src/common/behaviors/behavior_nametag.cpp
        src/common/behaviors/behavior_presence.cpp
        src/common/behaviors/behavior_peeking.cpp
        src/common/hotkey.cpp
        src/common/hotkey_cache.cpp
        src/common/event_bus.cpp
        src/common/mcp_server.cpp
        src/common/mcp_http_server.cpp
        src/common/accept_loop.cpp
        src/common/mcp_json_rpc.cpp
        src/common/mcp_handlers.cpp
        src/common/mcp_config_json.cpp
        src/common/ai_mcp_bridge.cpp
        src/common/ai_local_llm_mock.cpp
        src/common/ai_text_meme_mock.cpp
        src/common/ai_http_client_mock.cpp
        src/common/window_system_mock.cpp
        tests/common/test_item_window_logic.cpp
        tests/common/test_effect_window_logic.cpp
        tests/common/test_goose_window_size.mm
        tests/common/test_cg_renderer.mm
        tests/platform/macos/test_cg_primitives.mm
        tests/common/test_goose_render.mm
        tests/platform/macos/test_render_capture.mm
        tests/platform/macos/test_render_capture_prefs.mm
        tests/platform/macos/test_config_gui_detail.mm
        tests/platform/macos/test_bundled_fonts.mm
        src/platform/macos/config_gui_detail.mm
        src/platform/macos/config_gui_ai.mm
        src/platform/macos/config_gui_ai_sections.mm
        src/platform/macos/config_gui_ai_handlers.mm
        src/platform/macos/config_gui_ai_prompts.mm
        src/platform/macos/config_gui_ai_connection.mm
        src/platform/macos/render_capture.mm
        tests/common/test_config_gui_rendering.mm
        tests/platform/macos/test_window_lifecycle.mm
        tests/platform/macos/test_goose_rendering.mm
        tests/common/test_gui_config.mm
        tests/common/test_linux_panel.cpp
        tests/common/test_local_llm.cpp
        tests/common/test_behavior_ai.mm
        tests/common/test_ai_helpers.mm
        tests/common/test_effect_registration.mm
        tests/common/test_effect_reg_live.mm
        tests/platform/macos/test_behavior_element_window.mm
        tests/platform/macos/test_mac_cursor_backend.mm
        tests/common/test_world_utils.mm
        tests/common/test_behavior_health.mm
        tests/common/test_behavior_rainbow.mm
        tests/common/test_behavior_acid.mm
        tests/common/test_behavior_nametag.mm
        tests/common/test_behavior_peeking.mm
        tests/common/test_behavior_anger.mm
        tests/common/test_behavior_presence.mm
        tests/common/test_behavior_honcker.mm
        tests/common/test_behavior_drag.mm
        tests/common/test_behavior_breadcrumbs.mm
        tests/common/test_behavior_hats.mm
        tests/common/test_behavior_toys.mm
        tests/common/test_behavior_interactive_drops.mm
        tests/common/test_behavior_pomodoro.mm
        tests/common/test_behavior_pomodoro_render.mm
        tests/common/test_behavior_jail.mm
        tests/common/test_behavior_portal.mm
        src/common/goose_drawing.mm
        src/common/item_renderer.mm
        src/common/world_utils.mm
        src/common/behaviors/ai_http_client.mm
        src/common/behaviors/ai_provider_route.cpp
        src/common/behaviors/ai_model_profiles.mm
        src/common/behaviors/ai_fallback_reply.mm
        src/common/behaviors/ai_think_block_stripper.mm
        src/common/behaviors/ai_local_llm_adapter.mm
        src/common/behaviors/ai_prompt_builder.mm
        src/common/behaviors/ai_text_meme.mm
        src/common/behaviors/local_llm_tokenizer.mm
        src/common/behaviors/local_llm_model.mm
        src/common/behaviors/local_llm_inference.mm
        src/platform/macos/window.mm
        src/platform/macos/cursor_backend.mm
        src/platform/macos/platform_input.mm
        src/platform/macos/tick_manager.mm
        src/platform/macos/item_drag_controller.mm
        tests/platform/macos/test_renderer.mm
        tests/platform/macos/test_gui_accessibility.mm
        tests/platform/macos/test_gui_statusbar_chat.mm
        tests/platform/macos/test_gui_accessibility_goose_view.mm
        tests/platform/macos/test_dragging_integration.mm
        tests/platform/macos/test_headless_rendering.mm
        tests/platform/macos/test_drag_controller.mm
        tests/platform/macos/test_window_trail.mm
    )
    target_enable_asan(CadGooseTests)
    add_dependencies(CadGooseTests CompileSwiftFoundationLLM)
    # The preferences window is linked into the app only (but for its detail pane and AI tab): its test runs the
    # built app's own `--render` (tests/platform/macos/test_render_capture_prefs.mm).
    add_dependencies(CadGooseTests CadGoose)
    target_compile_definitions(CadGooseTests PRIVATE CG_APP_BINARY="$<TARGET_FILE:CadGoose>")
    set_source_files_properties(tests/platform/macos/test_bundled_fonts.mm PROPERTIES COMPILE_DEFINITIONS "CG_SOURCE_ROOT=\"${CMAKE_CURRENT_SOURCE_DIR}\"")
    
    if(APPLE)
        target_sources(CadGooseTests PRIVATE 
            src/common/cursor_backend.cpp 
            src/common/world_utils.mm
            src/platform/macos/window.mm
            src/platform/macos/cursor_backend.mm 
            src/platform/macos/tick_manager.mm
            src/platform/macos/item_drag_controller.mm
            src/platform/macos/item_window.mm
            src/platform/macos/item_window_test.mm
            src/platform/macos/effect_window.mm
            src/platform/macos/effect_registration.mm
            src/platform/macos/effect_reg_footprint.mm
            src/platform/macos/effect_reg_pomodorobed.mm
            src/platform/macos/behavior_element_window.mm
            src/platform/macos/audio.mm
            tests/common/command_socket_stub.cpp
            tests/platform/macos/test_renderer.mm
            tests/platform/macos/test_gui_accessibility.mm
            tests/platform/macos/test_dragging_integration.mm
            tests/platform/macos/test_headless_rendering.mm
            tests/platform/macos/test_window_trail.mm
        src/platform/macos/assets.mm
        )
    target_link_libraries(CadGooseTests
        toml11
        ${COCOA_LIBRARY}
        ${AVFOUNDATION_LIBRARY}
        ${COREGRAPHICS_LIBRARY}
        ${COREAUDIO_LIBRARY}
        ${APPLICATIONSERVICES_LIBRARY}
        ${CURL_LIBRARY}
        ${COREML_LIBRARY}
        ${COREVIDEO_LIBRARY}
        ${QUARTZCORE_LIBRARY}
        ${SWIFT_OBJ}
        GTest::GTest
        GTest::Main
        Threads::Threads
        ${CG_MIMALLOC}
    )
    target_link_options(CadGooseTests PRIVATE "-L/usr/lib/swift")
    else()
        target_link_libraries(CadGooseTests
            GTest::GTest
            GTest::Main
            Threads::Threads
        )
    endif()
    
    target_include_directories(CadGooseTests PUBLIC
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${CMAKE_CURRENT_SOURCE_DIR}/src/common
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform/macos
    )

    # The reset seams in include/test_seams.h compile into this binary only;
    # the app never defines CG_TEST_SEAMS, so it cannot call one (G0.13).
    target_compile_definitions(CadGooseTests PRIVATE CG_TEST_SEAMS=1)
    
    if(APPLE)
        set_target_properties(CadGooseTests PROPERTIES
            COMPILE_FLAGS "-fobjc-arc"
        )
    endif()
    
    # Register the gtest binary with CTest. enable_testing() is required or
    # `ctest` finds no tests (which is why CI silently never ran them).
    # WORKING_DIRECTORY = source tree so the suite finds Assets/ at runtime.
    enable_testing()
    # CI gtest filter — derived from the single source tests/gtest_ci_filter.txt
    # (per-exclusion reasons live there). Do NOT copy values into this file or
    # into scripts/run_tests_ci.sh; tools/check_gtest_filter_parity.py fails
    # the gate when the call sites disagree (ROADMAP G0.2). Non-comment,
    # non-empty lines join with ':'; empty after parsing is a broken source,
    # and configuring a gate that runs everything is worse than failing here.
    # ENCODING UTF-8: without it file(STRINGS) keeps only runs of printable
    # ASCII, so every em dash in a comment split the line and its tail became
    # a "filter token" -- ctest then ran a filter that matched ZERO tests and
    # reported Passed (found 2026-10-17). Every token is validated as a gtest
    # pattern below, so prose can never again pass for a filter.
    file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/tests/gtest_ci_filter.txt"
         CG_TEST_GTEST_FILTER_LINES ENCODING UTF-8)
    set(CG_TEST_GTEST_FILTER_PARTS)
    foreach(CG_FILTER_LINE IN LISTS CG_TEST_GTEST_FILTER_LINES)
        string(STRIP "${CG_FILTER_LINE}" CG_FILTER_LINE)
        if(CG_FILTER_LINE AND NOT CG_FILTER_LINE MATCHES "^#")
            if(NOT CG_FILTER_LINE MATCHES "^-?[A-Za-z0-9_*?./:-]+$")
                message(FATAL_ERROR
                    "tests/gtest_ci_filter.txt: '${CG_FILTER_LINE}' is not a gtest "
                    "filter pattern (comment lines must start with '#').")
            endif()
            list(APPEND CG_TEST_GTEST_FILTER_PARTS "${CG_FILTER_LINE}")
        endif()
    endforeach()
    if(NOT CG_TEST_GTEST_FILTER_PARTS)
        message(FATAL_ERROR
            "tests/gtest_ci_filter.txt yielded no filter tokens — refusing to "
            "register CadGooseTests with an (implicitly unfiltered) add_test.")
    endif()
    string(REPLACE ";" ":" CG_TEST_GTEST_FILTER "${CG_TEST_GTEST_FILTER_PARTS}")
    add_test(NAME CadGooseTests
             COMMAND CadGooseTests --gtest_filter=${CG_TEST_GTEST_FILTER}
             WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})

    # ThreadSanitizer suite (ROADMAP M1.2, M1.6): cmake/TestsTsan.cmake. Not in
    # the coverage build: its ctest run reads only CadGooseTests' profile, and
    # the TSan binary there was a second run of the tsan step's suite, 13.6-17.6 s
    # a push for 0 regions (CG.TAUDTSANCOV; scripts/check_coverage.sh pins the set).
    if(NOT CODE_COVERAGE)
        include(cmake/TestsTsan.cmake)
    endif()

    # Regression guard — runs AFTER the suite (DEPENDS) and fails if the run
    # left anything dirty or untracked under tracked config/. Structural gate
    # for the test-sandbox leak class; see scripts/check_config_clean.cmake.
    add_test(NAME config_tree_clean_after_tests
             COMMAND ${CMAKE_COMMAND} -P ${CMAKE_CURRENT_SOURCE_DIR}/scripts/check_config_clean.cmake
             WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})
    set_tests_properties(config_tree_clean_after_tests PROPERTIES DEPENDS CadGooseTests)

    # Standalone E2E targets — require a display server (ScreenCaptureKit).
    # Every gate's ctest excludes them by label (`-LE requires_display`), and no gate
    # runs them, so they are EXCLUDE_FROM_ALL: a plain `cmake --build` (the release
    # and the coverage build) no longer compiles them, 14 ninja edges and 19.2 s
    # compile CPU cold per build (CG.TAUDDISPLAYALL). Their runners
    # (tools/profiling/run_*_test.sh) build them by name; `ctest -L requires_display`
    # builds them first through the display_test_binaries fixture, so it never runs
    # a missing or stale binary. tests/profiling/test_default_build_set.sh holds the
    # rule: an executable in `all` is the app or one some gate's ctest runs.
    set(CADGOOSE_DISPLAY_TESTS trail_detection_test soak_fetch_test multi_goose_test)
    add_test(NAME display_test_binaries
             COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --config $<CONFIG>
                     --target ${CADGOOSE_DISPLAY_TESTS})
    set_tests_properties(display_test_binaries PROPERTIES
        LABELS "requires_display" FIXTURES_SETUP display_test_binaries)
    foreach(display_test IN LISTS CADGOOSE_DISPLAY_TESTS)
        add_test(NAME ${display_test} COMMAND ${display_test}
                 WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})
        set_tests_properties(${display_test} PROPERTIES
            LABELS "requires_display" FIXTURES_REQUIRED display_test_binaries)
    endforeach()

    # Trail detection test — standalone binary, not a gtest.
    # Connects to running CadGoose app via Unix socket, captures screenshots,
    # and analyzes pixels for window trail artifacts.
    add_executable(trail_detection_test EXCLUDE_FROM_ALL
        tests/platform/macos/test_window_trail_detection.mm
        src/platform/macos/command_socket.mm
        src/common/accept_loop.cpp
    )
    target_enable_asan(trail_detection_test)
    target_include_directories(trail_detection_test PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform/macos
        ${CMAKE_CURRENT_SOURCE_DIR}/src/common
    )
    if(APPLE)
        find_library(SCREEN_CAPTURE_KIT_LIBRARY ScreenCaptureKit)
        find_library(CORE_VIDEO_LIBRARY CoreVideo)
        find_library(CORE_MEDIA_LIBRARY CoreMedia)
        target_link_libraries(trail_detection_test PRIVATE
            ${COCOA_LIBRARY}
            ${COREGRAPHICS_LIBRARY}
            ${SCREEN_CAPTURE_KIT_LIBRARY}
            ${CORE_VIDEO_LIBRARY}
            ${CORE_MEDIA_LIBRARY}
            Threads::Threads
        )
    set_target_properties(trail_detection_test PROPERTIES
        COMPILE_FLAGS "-fobjc-arc"
    )

    add_executable(soak_fetch_test EXCLUDE_FROM_ALL
        tests/platform/macos/test_soak_fetch_visibility.mm
        src/platform/macos/command_socket.mm
        src/common/accept_loop.cpp
    )
    target_enable_asan(soak_fetch_test)
    target_include_directories(soak_fetch_test PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform/macos
        ${CMAKE_CURRENT_SOURCE_DIR}/src/common
    )
    target_link_libraries(soak_fetch_test PRIVATE
        ${COCOA_LIBRARY}
        ${COREGRAPHICS_LIBRARY}
        ${SCREEN_CAPTURE_KIT_LIBRARY}
        ${CORE_VIDEO_LIBRARY}
        ${CORE_MEDIA_LIBRARY}
        Threads::Threads
    )
    set_target_properties(soak_fetch_test PROPERTIES
        COMPILE_FLAGS "-fobjc-arc"
    )

    add_executable(multi_goose_test EXCLUDE_FROM_ALL
        tests/platform/macos/test_multi_goose.mm
        src/platform/macos/command_socket.mm
        src/common/accept_loop.cpp
    )
    target_enable_asan(multi_goose_test)
    target_include_directories(multi_goose_test PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform/macos
        ${CMAKE_CURRENT_SOURCE_DIR}/src/common
    )
    target_link_libraries(multi_goose_test PRIVATE
        ${COCOA_LIBRARY}
        ${COREGRAPHICS_LIBRARY}
        ${SCREEN_CAPTURE_KIT_LIBRARY}
        ${CORE_VIDEO_LIBRARY}
        ${CORE_MEDIA_LIBRARY}
        Threads::Threads
    )
    set_target_properties(multi_goose_test PROPERTIES
        COMPILE_FLAGS "-fobjc-arc"
    )

    # One-off QA probe: dumps the pixel format ScreenCaptureKit actually
    # delivers (BGRA vs RGBA confusion once broke trail detection). Not an
    # assertion test — a diagnostic that saves /tmp/test_captured_frame.png.
    add_executable(pixel_format_probe EXCLUDE_FROM_ALL
        tests/platform/macos/test_pixel_format_debug.mm
    )
    target_include_directories(pixel_format_probe PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform/macos
    )
    target_link_libraries(pixel_format_probe PRIVATE
        ${COCOA_LIBRARY}
        ${COREGRAPHICS_LIBRARY}
        ${SCREEN_CAPTURE_KIT_LIBRARY}
        ${CORE_VIDEO_LIBRARY}
        ${CORE_MEDIA_LIBRARY}
        Threads::Threads
    )
    set_target_properties(pixel_format_probe PROPERTIES
        COMPILE_FLAGS "-fobjc-arc"
    )
endif()
endif()
