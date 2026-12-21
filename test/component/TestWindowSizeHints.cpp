// Copyright © 2025-2026 Sergio Stopkin.

/*
 * This file is part of PureGlUi. PureGlUi is free software:
 * you can redistribute it and/or modify it under the terms of the
 * GNU General Public License as published by the Free Software Foundation,
 * either version 3 of the License, or (at your option) any later version.
 *
 * PureGlUi is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
 * See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with PureGlUi. See the file COPYING. If not, see <https://www.gnu.org/licenses/>.
 */

/**
 * @file TestWindowSizeHints.cpp
 * @brief What the main window tells its OS of its size: the least it may be is the chrome's
 *        floor alone, never a dialog's, and it may be made any larger, maximized included
 *
 * A window manager tiles a window to half the screen - Super+arrows, Win+arrows, Fn+Ctrl on
 * macOS, a drag to the screen's edge - only while that least fits there, so a floor raised for
 * the widest dialog left no half to tile to. Whether a key then tiles is the desktop's own code,
 * checked by hand on each: what the window says is ours, read back from the OS itself
 * (nativegeometry.h). Not native Wayland, whose compositor is told and never asked
 */

#if defined(_WIN32) || defined(__APPLE__) || defined(HAVE_X11)

#include "nativegeometry.h"
#include "shelltest.h"
#include "ui/config.h"
#include "ui/res/type/bound.h"

#include <gtest/gtest.h>

namespace {

using WindowSizeHintsTest = PureGlUi::ShellTest;

// The res it loads has a dialog wider than this floor leaves room for: a floor raised to fit
// it fails here. Within a physical px, which the OS's whole px round to
TEST_F(WindowSizeHintsTest, TheLeastSizeIsTheChromeFloor)
{
    const auto &                 layout = m_shell.resManager().layout();
    const Ui::Res::Type::bound_t least  = PureGlUi::minSizeOf(mainWindow());
    EXPECT_NEAR(least.w, layout.windowMinWidth, Ui::toCss(1.0F)) << m_read;
    EXPECT_NEAR(least.h, layout.windowMinHeight, Ui::toCss(1.0F)) << m_read;
}

TEST_F(WindowSizeHintsTest, ItMayBeMadeAnyLarger) { EXPECT_TRUE(PureGlUi::isResizable(mainWindow())) << m_read; }

} // namespace

#endif
