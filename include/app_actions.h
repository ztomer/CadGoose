#pragma once

#include <string>
#include <vector>

#ifdef __linux__
#include <gtk/gtk.h>
#endif

class Goose;

#ifdef __linux__
void AppActions_SetApplication(GtkApplication* app);
#else
void AppActions_SetApplication(void* app);
#endif

void AppActions_EnsureInitialGoose();
Goose* AppActions_SpawnGoose(const std::string& name = "");
#ifdef __APPLE__
Goose* AppActions_SpawnBabyStalin(const std::string& name = "");
#endif
void AppActions_ClearGeese();
// The look changed the kind of goose: new geese, the same desktop.
void AppActions_RemakeGeese();
void AppActions_Quit();
std::string AppActions_GetStatus();
std::string AppActions_HandleCommand(const std::vector<std::string>& args);
