# Keep window/session active by nudging the mouse via SendInput (resets idle timer properly).
# Run:  powershell -ExecutionPolicy Bypass -File keep_active.ps1
# Stop: Ctrl+C or close the window.

Add-Type @"
using System;
using System.Runtime.InteropServices;

public class KeepAlive {

    [DllImport("kernel32.dll")]
    public static extern uint SetThreadExecutionState(uint esFlags);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

    // INPUT union must be sized to the LARGEST member.
    // On 64-bit, KEYBDINPUT is 16 bytes and MOUSEINPUT is 28 bytes.
    // We pad the union to 28 bytes so the struct size is correct.
    [StructLayout(LayoutKind.Explicit, Size = 28)]
    public struct INPUTUNION {
        [FieldOffset(0)] public MOUSEINPUT mi;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int     dx;
        public int     dy;
        public uint    mouseData;
        public uint    dwFlags;
        public uint    time;
        public IntPtr  dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT {
        public uint      type;       // 0 = MOUSE
        public INPUTUNION u;
    }

    // MOUSEEVENTF_MOVE (0x0001) | MOUSEEVENTF_MOVE_NOCOALESCE (0x2000)
    // NOCOALESCE prevents Windows from merging/ignoring the two micro-moves.
    private const uint MOUSEEVENTF_MOVE            = 0x0001;
    private const uint MOUSEEVENTF_MOVE_NOCOALESCE = 0x2000;

    public static uint NudgeMouse() {
        INPUT[] inputs = new INPUT[2];

        // Move right 1 px
        inputs[0].type          = 0;
        inputs[0].u.mi.dx       = 1;
        inputs[0].u.mi.dy       = 0;
        inputs[0].u.mi.dwFlags  = MOUSEEVENTF_MOVE | MOUSEEVENTF_MOVE_NOCOALESCE;

        // Move left 1 px (net movement = 0)
        inputs[1].type          = 0;
        inputs[1].u.mi.dx       = -1;
        inputs[1].u.mi.dy       = 0;
        inputs[1].u.mi.dwFlags  = MOUSEEVENTF_MOVE | MOUSEEVENTF_MOVE_NOCOALESCE;

        return SendInput(2, inputs, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void PreventSleep() {
        // ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED
        SetThreadExecutionState(0x80000003u);
    }
}
"@

Write-Host "Keep-active started. Press Ctrl+C to stop." -ForegroundColor Green

# Set execution state once (ES_CONTINUOUS makes it persistent until cleared)
[KeepAlive]::PreventSleep()

$interval = 45   # seconds between nudges
$count    = 0

while ($true) {
    $sent = [KeepAlive]::NudgeMouse()

    $count++
    $ts = Get-Date -Format "HH:mm:ss"

    if ($sent -eq 2) {
        Write-Host "[$ts] Nudge #$count sent OK" -ForegroundColor Cyan
    } else {
        $err = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
        Write-Host "[$ts] Nudge #$count FAILED  (SendInput returned $sent, Win32 error $err)" -ForegroundColor Red
    }

    Start-Sleep -Seconds $interval
}