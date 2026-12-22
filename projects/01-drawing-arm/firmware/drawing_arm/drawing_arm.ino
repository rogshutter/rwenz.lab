// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
#include "controller.h"
void setup() { Controller::begin(); }
void loop() { Controller::poll(); }
