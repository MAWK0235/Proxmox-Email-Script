# Proxmox Daily Health Report Script

This `statusMail.sh` script is designed to send a daily email with a health report of your Proxmox server. The report includes key information about the host system, storage status, and detailed usage for all running virtual machines (VMs) and containers.

## Features

  - **System Summary:** Reports on CPU usage, memory usage, uptime, and kernel version of the host.
  - **Storage Status:** Provides an overview of all Proxmox storage.
  - **Running VM Details:** Lists all active VMs with their CPU, memory, and disk usage.
  - **Running Container Details:** Lists all active containers with their CPU, memory, and disk usage.
  - **Email Formatting:** The report is formatted as an easy-to-read HTML email.

## Prerequisites

  - A Proxmox server with `mailutils` installed. If you don't have it, you can install it on Debian/Ubuntu with:

    ```bash
    sudo apt update
    sudo apt install mailutils -y
    ```

  - A functioning Mail Transfer Agent (MTA) configured on your Proxmox server. This is necessary for the `mail` command to work. A simple setup can be done using a service like Gmail with `msmtp`.

## How to Use

### 1\. Create the Script File

First, create a new file named `statusMail.sh` on your Proxmox server.

```bash
nano statusMail.sh
```

Copy and paste the entire script content into this file.

### 2\. Configure the Script

You need to edit the script to insert your email addresses. Open the `statusMail.sh` file and replace the placeholder values at the top of the script.

```bash
# Email settings
recipient="<insert your email>"
sender="<insert sender>" # e.g., "proxmox-alerts@yourdomain.com"
subject="Proxmox Daily Health Report - $(hostname) $(date +'%Y-%m-%d')"
```

### 3\. Make the Script Executable

After saving the file, make the script executable.

```bash
chmod +x statusMail.sh
```

### 4\. Create a Cron Job

To run this script automatically every day, you'll need to set up a cron job. This example shows how to run the script every morning at 7:00 AM.

Open the crontab editor:

```bash
crontab -e
```

Add the following line to the end of the file. This assumes you placed the script in the `/root/` directory.

```bash
0 7 * * * /root/statusMail.sh
```

Save and exit the crontab editor. The script will now run daily at 7:00 AM and send the health report to the specified email address.

**Note:** You can adjust the cron schedule to your preference. The format is `minute hour day_of_month month day_of_week`. For example, `30 14 * * *` would run the script every day at 2:30 PM.

-----

### Troubleshooting

  - **No email is being received:** Double-check that `mailutils` is installed and that your MTA (like `postfix` or `msmtp`) is correctly configured on your server to send emails.
  - **Permission Denied:** Ensure the script is executable by running `chmod +x statusMail.sh`.
  - **`command not found`:** Make sure the full path to the script is correct in your cron job.
