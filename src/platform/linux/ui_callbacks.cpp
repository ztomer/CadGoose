#include "ui.h"
#include "random_util.h"
#include "ui_debug.h"
#include "ui_controls.h"
#include "ui_escape.h"
#include "world.h"
#include "config.h"
#include "goose.h"
#include "goose_activity.h"
#include "actor.h"
#include <string>

// Widgets exposed for control panel
GtkWidget* g_entryGooseName = nullptr;
GtkWidget* g_chkRandomizeBias = nullptr;
GtkWidget* g_mouseSlider = nullptr;
GtkWidget* g_labelMouseVal = nullptr;
GtkWidget* g_noteSlider = nullptr;
GtkWidget* g_labelNoteVal = nullptr;
GtkWidget* g_memeSlider = nullptr;
GtkWidget* g_labelMemeVal = nullptr;
GtkWidget* g_labelSelectedInfo = nullptr;
GtkWidget* g_chkGooseCursorEnabled = nullptr;
GtkWidget* g_sliderGooseSnatchDur = nullptr;
GtkWidget* g_labelGooseSnatchDur = nullptr;
GtkApplication* g_uiApp = nullptr;

// Forward decls
void cb_clear(GtkButton*, gpointer);
void RefreshSelectedGooseUi();
void ClearAllGooseState();

static void ApplyDefaultsToGoose(Goose* g) {
    if (!g) return;
    g->cursorChaseEnabled = g_config.cursor.chaseEnabled;
    g->snatchDuration = g_config.snatch.duration;
}

void cb_goose_copy_defaults(GtkButton*, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    ApplyDefaultsToGoose(g);
    RefreshSelectedGooseUi();
}

void cb_goose_apply_to_all(GtkButton*, gpointer) {
    Goose* src = GetGooseById(g_world.selectedGooseId);
    if (!src) return;
    for (auto* g : ActorManager::Instance().getGeese()) {
        g->cursorChaseEnabled = src->cursorChaseEnabled;
        g->snatchDuration = src->snatchDuration;
    }
    RefreshSelectedGooseUi();
}

// --- Callbacks ---------------------------------------------------------------
void cb_spawn(GtkButton*, gpointer) {
    std::string name = "";
    if (g_entryGooseName) {
        const char* txt = gtk_editable_get_text(GTK_EDITABLE(g_entryGooseName));
        if (txt) name = txt;
        gtk_editable_set_text(GTK_EDITABLE(g_entryGooseName), "");
    }
    if (name.empty()) name = "Goose " + std::to_string(g_world.nextId);
    Goose* gptr = new Goose(g_world.nextId++, name, g_world.screenWidth, g_world.screenHeight);
    ActorManager::Instance().add(gptr);
    Goose& g = *gptr;
    bool randize = true;
    if (g_chkRandomizeBias) randize = gtk_check_button_get_active(GTK_CHECK_BUTTON(g_chkRandomizeBias));
    if (randize) {
        g.attackMouseBias = rng_util::RandRange(51);
        g.memeFetchBias = rng_util::RandRange(61);
        g.noteFetchBias = rng_util::RandRange(41);
    } else {
        g.attackMouseBias = 0;
        g.memeFetchBias = 0;
        g.noteFetchBias = 0;
    }
}
void cb_clear(GtkButton*, gpointer) { ClearAllGooseState(); }
void cb_clear_log(GtkButton*, gpointer) { g_world.uiLog.clear(); }

void cb_fetch_meme(GtkButton*, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (g) g->ForceFetch(FetchType::Meme, g_world.screenWidth, g_world.screenHeight);
}
void cb_fetch_text(GtkButton*, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (g) g->ForceFetch(FetchType::Text, g_world.screenWidth, g_world.screenHeight);
}
void cb_select_goose(GtkSpinButton* spin, gpointer) {
    g_world.selectedGooseId = (int)gtk_spin_button_get_value(spin);
    RefreshSelectedGooseUi();
}

void RefreshSelectedGooseUi() {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (g_labelSelectedInfo) {
        if (!g) {
            gtk_label_set_text(GTK_LABEL(g_labelSelectedInfo), "Selected: (none)");
        } else {
            const char* heldStr = g->heldItem ? (g->heldItem->type == ItemData::MEME ? "MEME" : "NOTE") : "none";
            char buf[256];
            snprintf(buf, sizeof(buf), "Selected: ID %d | %s | held:%s | pos:(%.0f,%.0f) | cursorGrab:%s",
                     g->id, Goose_ActivityName(*g), heldStr, g->pos.x, g->pos.y, (g_world.cursorGrabberId == g->id) ? "Y" : "N");
            gtk_label_set_text(GTK_LABEL(g_labelSelectedInfo), buf);
        }
    }
    if (g) {
        if (g_mouseSlider) gtk_range_set_value(GTK_RANGE(g_mouseSlider), g->attackMouseBias);
        if (g_noteSlider) gtk_range_set_value(GTK_RANGE(g_noteSlider), g->noteFetchBias);
        if (g_memeSlider) gtk_range_set_value(GTK_RANGE(g_memeSlider), g->memeFetchBias);
        if (g_labelMouseVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->attackMouseBias); gtk_label_set_text(GTK_LABEL(g_labelMouseVal), buf); }
        if (g_labelNoteVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->noteFetchBias); gtk_label_set_text(GTK_LABEL(g_labelNoteVal), buf); }
        if (g_labelMemeVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->memeFetchBias); gtk_label_set_text(GTK_LABEL(g_labelMemeVal), buf); }
        if (g_chkGooseCursorEnabled) gtk_check_button_set_active(GTK_CHECK_BUTTON(g_chkGooseCursorEnabled), g->cursorChaseEnabled);
        if (g_sliderGooseSnatchDur) gtk_range_set_value(GTK_RANGE(g_sliderGooseSnatchDur), g->snatchDuration);
        if (g_labelGooseSnatchDur) { char buf[32]; snprintf(buf, sizeof(buf), "%.1fs", g->snatchDuration); gtk_label_set_text(GTK_LABEL(g_labelGooseSnatchDur), buf); }
    }
}

void cb_set_mouse_bias(GtkRange* r, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (!g) return;
    g->attackMouseBias = (int)gtk_range_get_value(r);
    if (g_labelMouseVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->attackMouseBias); gtk_label_set_text(GTK_LABEL(g_labelMouseVal), buf); }
}
void cb_set_note_bias(GtkRange* r, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (!g) return;
    g->noteFetchBias = (int)gtk_range_get_value(r);
    if (g_labelNoteVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->noteFetchBias); gtk_label_set_text(GTK_LABEL(g_labelNoteVal), buf); }
}
void cb_set_meme_bias(GtkRange* r, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (!g) return;
    g->memeFetchBias = (int)gtk_range_get_value(r);
    if (g_labelMemeVal) { char buf[32]; snprintf(buf, sizeof(buf), "%d%%", g->memeFetchBias); gtk_label_set_text(GTK_LABEL(g_labelMemeVal), buf); }
}
void cb_goose_cursor_toggle(GtkCheckButton* b, gpointer) { Goose* g = GetGooseById(g_world.selectedGooseId); if (g) g->cursorChaseEnabled = gtk_check_button_get_active(b); }
void cb_goose_snatch_dur(GtkRange* r, gpointer) { Goose* g = GetGooseById(g_world.selectedGooseId); if (!g) return; g->snatchDuration = (float)gtk_range_get_value(r); if (g_labelGooseSnatchDur) { char buf[32]; snprintf(buf, sizeof(buf), "%.1fs", g->snatchDuration); gtk_label_set_text(GTK_LABEL(g_labelGooseSnatchDur), buf); } }


void cb_reset_biases_selected(GtkButton*, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (!g) return;
    g->attackMouseBias = 0;
    g->noteFetchBias = 0;
    g->memeFetchBias = 0;
    ApplyDefaultsToGoose(g);
    RefreshSelectedGooseUi();
}
void cb_randomize_biases_selected(GtkButton*, gpointer) {
    Goose* g = GetGooseById(g_world.selectedGooseId);
    if (!g) return;
    g->attackMouseBias = rng_util::RandRange(101);
    g->noteFetchBias = rng_util::RandRange(101);
    g->memeFetchBias = rng_util::RandRange(101);
    g->cursorChaseEnabled = (rng_util::RandRange(2)) == 0;
    g->snatchDuration = 1.0f + (float)(rng_util::RandRange(10));
    RefreshSelectedGooseUi();
}
