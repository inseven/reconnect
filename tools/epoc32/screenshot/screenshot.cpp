// Reconnect -- Psion connectivity for macOS
//
// Copyright (C) 2024-2026 Jason Morley
//
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 2 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.

#include <e32base.h>
#include <w32std.h>

_LIT(KPanicCategory, "SCREENSHOT");
_LIT(KScreenshotFilename, "C:\\screenshot.mbm");

LOCAL_C void captureScreenshotL()
    {
    // Connect to the window server.
    RWsSession wsSession;
    User::LeaveIfError(wsSession.Connect());
    CleanupClosePushL(wsSession);

    // Get the current screen.
    CWsScreenDevice* screenDevice = new (ELeave) CWsScreenDevice(wsSession);
    CleanupStack::PushL(screenDevice);
    User::LeaveIfError(screenDevice->Construct());

    // Create a bitmap matching the screen.
    TSize screenSize = screenDevice->SizeInPixels();
    TDisplayMode displayMode = screenDevice->DisplayMode();
    CFbsBitmap* bitmap = new (ELeave) CFbsBitmap();
    CleanupStack::PushL(bitmap);
    User::LeaveIfError(bitmap->Create(screenSize, displayMode));

    // Copy the screen.
    User::LeaveIfError(screenDevice->CopyScreenToBitmap(bitmap));

    // Save the screenshot.
    User::LeaveIfError(bitmap->Save(KScreenshotFilename));

    // Clean up.
    CleanupStack::PopAndDestroy(); // bitmap
    CleanupStack::PopAndDestroy(); // screenDevice
    CleanupStack::PopAndDestroy(); // wsSession
    }

GLDEF_C TInt E32Main()
    {
    CTrapCleanup* cleanup = CTrapCleanup::New();
    TRAPD(error, captureScreenshotL());
    __ASSERT_ALWAYS(!error, User::Panic(KPanicCategory, error));
    delete cleanup;
    return 0;
    }

#if defined(__WINS__)
GLDEF_C TInt E32Dll(TDllReason)
    {
    return KErrNone;
    }
#endif
