# RustDesk Instance Manager GUI (rustdesk-multi-instance)

This project provides a graphical user interface (GUI) for managing multiple RustDesk instances on Windows. The tool allows you to select different configurations (instances) for RustDesk, enabling you to switch between private and public relay servers or manage separate environments.

![image](https://github.com/user-attachments/assets/67b48997-282a-4aea-a31f-2c4ae15dd80b)


---

## Features

- **Browse and Select RustDesk Executable**  
  Easily choose the `RustDesk.exe` executable for launching instances.

- **Instance Management**  
  - Browse and select a directory containing RustDesk instances.  
  - Create new RustDesk instances with independent configurations.  
  - Launch a selected instance directly from the GUI.

- **Configuration Isolation**  
  Each instance has its own `APPDATA` directory to maintain isolated settings.

---

## Prerequisites

- **Windows OS**  
  The script is designed to run on Windows operating systems.

- **RustDesk**  
  Ensure that RustDesk is installed on your system. You can download it from [RustDesk Official Website](https://rustdesk.com/).

- **PowerShell**  
  Requires **PowerShell 4.x** or later.  

---

## Installation

1. **Clone the Repository**  
   ```bash
   git clone https://github.com/suuhm/rustdesk-multi-instance.git
   cd rustdesk-multi-instance
   ```

2. **Run the Script**  
   Open PowerShell as Administrator and execute the script:  
   ```powershell
   .\rustdesk-multi-instance.ps1
   ```

   If script execution is blocked by the execution policy, start it like this
   (this does not change the system-wide policy):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\rustdesk-multi-instance.ps1
   ```

---

## Usage

1. **Browse RustDesk Executable**  
   - Click the "Browse RustDesk.exe" button to select the RustDesk executable file.

2. **Select Instance Directory**  
   - Use "Browse Instance Path" to choose a directory where RustDesk instances are stored.

3. **Create New Instances**  
   - Use the "Create Instance" button to set up a new instance.  
   - Default configurations will be copied to the new instance folder.

4. **Launch an Instance**  
   - Select an instance from the list and click "Start Instance" to launch RustDesk with the selected configuration.

---

## How It Works

- When you start an instance, the tool sets the `APPDATA` environment variable **for the launched RustDesk process** to the selected instance folder.  
- RustDesk then reads its configuration from `<InstancePath>\<InstanceName>\RustDesk\config\*.toml` instead of the default `%APPDATA%\RustDesk`.  
- This gives each instance its own RustDesk ID **and** its own server configuration (custom rendezvous/relay server).

> **Note:** `APPDATA` is set only for the child process (`$env:APPDATA`), so the launched RustDesk inherits it. The system-wide / user `APPDATA` is **not** changed.

---

## Operation / Important Notes

- **One instance at a time.** RustDesk is a single-instance application per user session. If a RustDesk process (or its tray/background service) is already running, a new start is forwarded to the running instance and your instance configuration is **not** loaded.  
  → Always stop RustDesk completely before switching instances (use the **Stop RustDesk** button and verify in Task Manager that no `rustdesk.exe` remains; stop the RustDesk service if installed). The tool warns you if an instance is still running.
- **This tool switches instances sequentially — it does not run two instances in parallel.** Truly running several instances side by side would require separate Windows user sessions, VMs, or sandboxes.
- **Setting a custom server.** After creating an instance, edit its
  `<InstancePath>\<InstanceName>\RustDesk\config\RustDesk2.toml` and enter your
  own rendezvous/relay server. It takes effect on the **next start** of that
  instance; changing it while RustDesk is running has no effect until restart,
  and an active remote session cannot be kept across the switch.
- **Switching the server ends any active session.** Because the server is only
  read at startup, changing instances/servers means stopping and restarting
  RustDesk, which drops a running remote-control session.

---

## Notes

- Ensure the directory containing instances has appropriate permissions for read/write access.  
- Each instance's configuration is stored in a separate folder to avoid conflicts.
- Requires an interactive (graphical) Windows session — the GUI cannot be used over a headless/SSH-only connection.

---

## Contributing

Contributions are welcome!  
If you'd like to improve the script, submit a pull request or open an issue.

---


Let me know if you want me to adjust anything!
