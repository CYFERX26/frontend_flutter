import asyncio
import websockets
import json
import logging
import subprocess

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - [%(levelname)s] - %(message)s'
)
logger = logging.getLogger(__name__)

# Constants
PORT = 8767
HOST = "0.0.0.0"

async def execute_iptables(command):
    """Executes an iptables command using sudo."""
    try:
        full_command = ["sudo", "iptables"] + command
        logger.info(f"Executing: {' '.join(full_command)}")
        
        process = await asyncio.create_subprocess_exec(
            *full_command,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE
        )
        stdout, stderr = await process.communicate()
        
        if process.returncode != 0:
            logger.error(f"Command failed: {stderr.decode().strip()}")
        else:
            logger.info("Command executed successfully")
            
    except Exception as e:
        logger.error(f"Failed to execute iptables command: {e}")

async def manage_ban(ip_address, duration_minutes):
    """
    Blocks an IP address using iptables. 
    If duration_minutes > 0, unbans after the duration.
    If duration_minutes == -1, the ban is permanent.
    """
    # 1. Block the IP (Drop all incoming packets from this source)
    # Check if rule exists to avoid duplicates could be added here, 
    # but -A (Append) is simple for this demonstration.
    await execute_iptables(["-A", "INPUT", "-s", ip_address, "-j", "DROP"])
    
    if duration_minutes == -1:
        logger.info(f"⛔ PERMANENTLY banned IP: {ip_address}")
        return

    logger.info(f"🚫 Banned IP: {ip_address} for {duration_minutes} minutes")

    # 2. Wait for the duration
    await asyncio.sleep(duration_minutes * 60)

    # 3. Unban the IP
    await execute_iptables(["-D", "INPUT", "-s", ip_address, "-j", "DROP"])
    logger.info(f"✅ Unbanned IP: {ip_address} after {duration_minutes} minutes")

async def ws_handler(websocket):
    """Handles incoming WebSocket connections and messages."""
    client_info = websocket.remote_address
    logger.info(f"Client connected: {client_info}")

    try:
        async for message in websocket:
            try:
                data = json.loads(message)
                logger.info(f"Received message: {data}")

                # Check for block command format: {"ip": "1.2.3.4", "time": 15}
                # Optional SOAR metadata: playbook_name, execution_id, step_id
                if 'ip' in data and 'time' in data:
                    ip = data['ip']
                    try:
                        # Ensure time is an integer
                        time_val = int(data['time'])
                        
                        # Log SOAR context if present
                        playbook = data.get('playbook_name', 'manual')
                        exec_id = data.get('execution_id', 'N/A')
                        step_id = data.get('step_id', 'N/A')
                        logger.info(f"📋 SOAR Context — Playbook: {playbook} | Execution: {exec_id} | Step: {step_id}")
                        
                        # Start the ban task in the background so it doesn't block the loop
                        asyncio.create_task(manage_ban(ip, time_val))
                        
                    except ValueError:
                        logger.error(f"Invalid time format for IP {ip}: {data['time']}")
                else:
                    logger.warning(f"Ignored unknown message format: {data}")

            except json.JSONDecodeError:
                logger.error("Failed to decode JSON message")
            except Exception as e:
                logger.error(f"Error processing message: {e}")

    except websockets.exceptions.ConnectionClosed:
        logger.info(f"Client disconnected: {client_info}")
    except Exception as e:
        logger.error(f"Connection error: {e}")

async def main():
    logger.info(f"🔥 Firewall Server starting on ws://{HOST}:{PORT}")
    logger.info("Ensure this script is run with permissions to execute 'sudo iptables'")
    
    async with websockets.serve(ws_handler, HOST, PORT):
        await asyncio.Future()  # Run forever

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        logger.info("Server stopped by user")
