#!/bin/bash

# Email settings
recipient="<insert your email>"
sender="<insert sender>"
subject="Proxmox Daily Health Report - $(hostname) $(date +'%Y-%m-%d')"

# === Host System Information ===

# Current CPU and Memory Usage
cpu_usage=$(grep 'cpu ' /proc/stat | awk '{usage=($2+$4)*100/($2+$4+$5)} END {printf "%.2f%%\n", usage}')
memory_info=$(free -h | grep 'Mem:' | awk '{print "Total: " $2 ", Used: " $3 ", Free: " $4}')
uptime_info=$(uptime -p)
kernel_version=$(uname -r)

# === Storage Status ===
storage_status=$(pvesm status)

# === Helper function to convert disk size to MB ===
convert_to_mb() {
  local value=$(echo "$1" | awk '{print $1}')
  local unit=$(echo "$1" | awk '{print $2}')
  case "$unit" in
    "KiB")
      echo "scale=2; $value / 1024" | bc
      ;;
    "MiB")
      echo "$value" | bc
      ;;
    "GiB")
      echo "scale=2; $value * 1024" | bc
      ;;
    "TiB")
      echo "scale=2; $value * 1024 * 1024" | bc
      ;;
    *)
      echo "0"
      ;;
  esac
}

# === Virtualization Status ===

# Get detailed info for all running VMs
vm_html_table="<table style=\"border-collapse: collapse; width: 100%;\">"
vm_html_table+="<thead style=\"background-color: #f2f2f2;\"><tr><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">ID</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Name</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">CPU</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Memory</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Disk Usage</th></tr></thead>"
vm_html_table+="<tbody>"
for vmid in $(qm list | awk 'NR>1 && $3=="running" {print $1}'); do
    name=$(qm list | awk -v vmid="$vmid" 'NR>1 && $1==vmid {print $2}')
    status_output=$(pvesh get /nodes/$(hostname)/qemu/$vmid/status/current)
    cpu_usage_raw=$(echo "$status_output" | awk '/^│ cpu / {print $4}')
    memory_used_raw=$(echo "$status_output" | awk '/^│ mem / {print $4, $5}')
    memory_total_raw=$(echo "$status_output" | awk '/^│ maxmem / {print $4, $5}')
    disk_used_raw=$(echo "$status_output" | awk '/^│ disk / {print $4, $5}')
    disk_total_raw=$(echo "$status_output" | awk '/^│ maxdisk / {print $4, $5}')
    memory_used_mb=$(convert_to_mb "$memory_used_raw")
    memory_total_mb=$(convert_to_mb "$memory_total_raw")
    disk_used_mb=$(convert_to_mb "$disk_used_raw")
    disk_total_mb=$(convert_to_mb "$disk_total_raw")
    cpu_usage=$(printf "%.2f\n" $(echo "scale=2; $cpu_usage_raw * 100" | bc))
    memory_usage=$(printf "%.2f\n" $(echo "scale=2; ($memory_used_mb / $memory_total_mb) * 100" | bc))
    disk_usage="Check Web"
    vm_html_table+="<tr><td style=\"border: 1px solid #ddd; padding: 8px;\">$vmid</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$name</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$cpu_usage%</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$memory_used_mb / $memory_total_mb MB ($memory_usage%)</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$disk_usage</td></tr>"
done
vm_html_table+="</tbody></table>"

# Get detailed info for all running Containers
ct_html_table="<table style=\"border-collapse: collapse; width: 100%;\">"
ct_html_table+="<thead style=\"background-color: #f2f2f2;\"><tr><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">ID</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Name</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">CPU</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Memory</th><th style=\"border: 1px solid #ddd; padding: 8px; text-align: left;\">Disk Usage</th></tr></thead>"
ct_html_table+="<tbody>"
for vmid in $(pct list | awk 'NR>1 && $2=="running" {print $1}'); do
    name=$(pct list | awk -v vmid="$vmid" 'NR>1 && $1==vmid {print $NF}')
    status_output=$(pvesh get /nodes/$(hostname)/lxc/$vmid/status/current)
    cpu_usage_raw=$(echo "$status_output" | awk '/^│ cpu / {print $4}')
    memory_used_raw=$(echo "$status_output" | awk '/^│ mem / {print $4, $5}')
    memory_total_raw=$(echo "$status_output" | awk '/^│ maxmem / {print $4, $5}')
    disk_used_raw=$(echo "$status_output" | awk '/^│ disk / {print $4, $5}')
    disk_total_raw=$(echo "$status_output" | awk '/^│ maxdisk / {print $4, $5}')
    memory_used_mb=$(convert_to_mb "$memory_used_raw")
    memory_total_mb=$(convert_to_mb "$memory_total_raw")
    disk_used_mb=$(convert_to_mb "$disk_used_raw")
    disk_total_mb=$(convert_to_mb "$disk_total_raw")
    cpu_usage=$(printf "%.2f\n" $(echo "scale=2; $cpu_usage_raw * 100" | bc))
    memory_usage=$(printf "%.2f\n" $(echo "scale=2; ($memory_used_mb / $memory_total_mb) * 100" | bc))
    disk_usage=$(printf "%.2f\n" $(echo "scale=2; ($disk_used_mb / $disk_total_mb) * 100" | bc))
    ct_html_table+="<tr><td style=\"border: 1px solid #ddd; padding: 8px;\">$vmid</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$name</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$cpu_usage%</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$memory_used_mb / $memory_total_mb MB ($memory_usage%)</td><td style=\"border: 1px solid #ddd; padding: 8px;\">$disk_usage% Used</td></tr>"
done
ct_html_table+="</tbody></table>"

# === Proxmox Task Log ===
task_log_header="Recent Proxmox Tasks:"
task_log_content=$(journalctl --no-pager -u 'pveproxy.service' --since "24 hours ago" | grep -E 'task.+' | tail -n 20)

# === Proxmox Cluster Log ===
cluster_log_header="Last 50 lines of the Proxmox Cluster Log:"
cluster_log_content=$(journalctl -u pve-cluster -n 50 --no-pager)

# === Format the Email Body ===
email_body=$(cat <<EOF
<!DOCTYPE html>
<html>
<head>
<style>
body { font-family: Arial, sans-serif; }
pre { background-color: #f4f4f4; padding: 10px; border: 1px solid #ddd; white-space: pre-wrap; }
table { border-collapse: collapse; width: 100%; }
th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
th { background-color: #f2f2f2; }
</style>
</head>
<body>
<h2>Proxmox Daily Health Report - $(hostname) $(date +'%Y-%m-%d')</h2>
<p>Hello,</p>
<p>Here is your detailed daily health report for Proxmox server: $(hostname)</p>

<h3>System Status</h3>
<pre>
- CPU Usage: $cpu_usage
- Memory Usage: $memory_info
- Uptime: $uptime_info
- Kernel Version: $kernel_version
</pre>

<h3>Storage Status</h3>
<pre>$storage_status</pre>

<h3>Running VMs</h3>
$vm_html_table

<h3>Running Containers</h3>
$ct_html_table

<p>This report was generated on $(date).</p>
<p>Best regards,<br>Your Proxmox Server</p>
</body>
</html>
EOF
)

# Send the email with HTML content type
echo "$email_body" | mail -s "$subject" -a "Content-Type: text/html" -a "From: $sender" "$recipient"
