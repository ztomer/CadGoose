#pragma once
#include <gtk/gtk.h>

void activate_control_panel(GtkApplication* app);

extern GtkWidget* g_entryGooseName;
extern GtkWidget* g_chkRandomizeBias;
extern GtkWidget* g_mouseSlider;
extern GtkWidget* g_labelMouseVal;
extern GtkWidget* g_noteSlider;
extern GtkWidget* g_labelNoteVal;
extern GtkWidget* g_memeSlider;
extern GtkWidget* g_labelMemeVal;
extern GtkWidget* g_labelSelectedInfo;
extern GtkWidget* g_chkGooseCursorEnabled;
extern GtkWidget* g_sliderGooseSnatchDur;
extern GtkWidget* g_labelGooseSnatchDur;
extern GtkApplication* g_uiApp;

void RefreshSelectedGooseUi();
void cb_spawn(GtkButton*, gpointer);
void cb_clear(GtkButton*, gpointer);
void cb_clear_log(GtkButton*, gpointer);
void cb_fetch_meme(GtkButton*, gpointer);
void cb_fetch_text(GtkButton*, gpointer);
void cb_select_goose(GtkSpinButton*, gpointer);
void cb_set_mouse_bias(GtkRange*, gpointer);
void cb_set_note_bias(GtkRange*, gpointer);
void cb_set_meme_bias(GtkRange*, gpointer);
void cb_goose_cursor_toggle(GtkCheckButton*, gpointer);
void cb_goose_snatch_dur(GtkRange*, gpointer);

void cb_goose_copy_defaults(GtkButton*, gpointer);
void cb_goose_apply_to_all(GtkButton*, gpointer);
void cb_randomize_biases_selected(GtkButton*, gpointer);
void cb_reset_biases_selected(GtkButton*, gpointer);
