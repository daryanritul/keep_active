# Keep CPC active using SendInput (resets idle timer properly).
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

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Explicit)]
    public struct INPUTUNION {
        [FieldOffset(0)] public MOUSEINPUT mi;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT {
        public uint type;
        public INPUTUNION u;
    }

    public static void NudgeMouse() {
        INPUT[] inputs = new INPUT[2];
        inputs[0].type = 0;
        inputs[0].u.mi.dx = 1;
        inputs[0].u.mi.dy = 0;
        inputs[0].u.mi.dwFlags = 0x0001;
        inputs[1].type = 0;
        inputs[1].u.mi.dx = -1;
        inputs[1].u.mi.dy = 0;
        inputs[1].u.mi.dwFlags = 0x0001;
        SendInput(2, inputs, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void PreventSleep() {
        SetThreadExecutionState(0x80000003u);
    }
}
"@

Write-Host "Keep-active started (SendInput). Press Ctrl+C to stop." -ForegroundColor Green

while ($true) {
    [KeepAlive]::PreventSleep()
    [KeepAlive]::NudgeMouse()
    Start-Sleep -Seconds 45
}