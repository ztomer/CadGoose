// goose_activity.h
// What a goose is doing, read from every place that knows a part of it: the jail,
// its bed, boredom, the breadcrumbs and its errand (GooseState). GooseState alone
// says WANDER for a goose that sleeps or sits in jail.
#pragma once

struct Goose;

// In jail or asleep in its bed: it stays where it is and starts nothing itself.
bool Goose_IsHeld(const Goose& goose);

// In words for a status line, the most specific first: "In Jail", "Sleeping",
// "Lying Down", "Eating", else the errand ("Wandering", "Fetching", ...).
const char* Goose_ActivityName(const Goose& goose);
