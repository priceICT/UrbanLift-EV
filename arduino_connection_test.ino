/*
 * Arduino Connection Test
 * Simple code to establish and maintain USB serial connection with Flutter app
 * 
 * Features:
 * - USB serial communication
 * - Connection status reporting
 * - Basic command handling
 * - Heartbeat/ping functionality
 */

// Connection status
bool isConnected = false;
unsigned long lastHeartbeat = 0;
unsigned long connectionTimeout = 5000; // 5 seconds timeout

// Communication variables
String inputString = "";     // String to hold incoming data
bool stringComplete = false; // Whether the string is complete

void setup() {
  // Initialize serial communication
  Serial.begin(9600);
  
  // Wait for serial to be ready
  while (!Serial) {
    ; // Wait for serial port to connect
  }
  
  // Send ready signal
  Serial.println("ARDUINO_READY");
  Serial.println("Waiting for connection...");
}

void loop() {
  // Handle serial communication
  handleSerialCommunication();
  
  // Send heartbeat every 2 seconds if connected
  if (isConnected && (millis() - lastHeartbeat > 2000)) {
    sendHeartbeat();
    lastHeartbeat = millis();
  }
  
  // Check for connection timeout
  if (isConnected && (millis() - lastHeartbeat > connectionTimeout)) {
    isConnected = false;
    Serial.println("CONNECTION_TIMEOUT");
  }
}

void handleSerialCommunication() {
  // Read serial data
  while (Serial.available()) {
    char inChar = (char)Serial.read();
    inputString += inChar;
    
    if (inChar == '\n') {
      stringComplete = true;
    }
  }
  
  // Process complete command
  if (stringComplete) {
    inputString.trim(); // Remove whitespace and newline
    processCommand(inputString);
    inputString = "";
    stringComplete = false;
  }
}

void processCommand(String command) {
  // Update last heartbeat time
  lastHeartbeat = millis();
  
  // Acknowledge command received
  Serial.print("ACK: ");
  Serial.println(command);
  
  // Parse command
  if (command.equalsIgnoreCase("CONNECT")) {
    handleConnectCommand();
  }
  else if (command.equalsIgnoreCase("DISCONNECT")) {
    handleDisconnectCommand();
  }
  else if (command.equalsIgnoreCase("PING")) {
    handlePingCommand();
  }
  else if (command.equalsIgnoreCase("STATUS")) {
    handleStatusCommand();
  }
  else if (command.equalsIgnoreCase("HELLO")) {
    handleHelloCommand();
  }
  else if (command.startsWith("SCAN")) {
    handleScanCommand();
  }
  else {
    Serial.print("ERROR: Unknown command - ");
    Serial.println(command);
  }
}

void handleConnectCommand() {
  if (!isConnected) {
    isConnected = true;
    lastHeartbeat = millis();
    Serial.println("CONNECTED");
    Serial.println("Device: Arduino Vehicle Controller");
    Serial.println("Version: 1.0.0");
    Serial.println("Status: Ready");
  } else {
    Serial.println("ALREADY_CONNECTED");
  }
}

void handleDisconnectCommand() {
  if (isConnected) {
    isConnected = false;
    Serial.println("DISCONNECTED");
  } else {
    Serial.println("NOT_CONNECTED");
  }
}

void handlePingCommand() {
  Serial.println("PONG");
}

void handleStatusCommand() {
  Serial.println("=== STATUS ===");
  Serial.print("Connected: ");
  Serial.println(isConnected ? "Yes" : "No");
  Serial.print("Uptime: ");
  Serial.print(millis() / 1000);
  Serial.println(" seconds");
  Serial.print("Free Memory: ");
  Serial.print(freeMemory());
  Serial.println(" bytes");
  Serial.println("==============");
}

void handleHelloCommand() {
  Serial.println("Hello from Arduino!");
  Serial.println("Ready to receive commands.");
}

void handleScanCommand() {
  Serial.println("SCAN_START");
  delay(1000); // Simulate scanning time
  Serial.println("SCAN_RESULT: Arduino Vehicle Controller found");
  Serial.println("SCAN_COMPLETE");
}

void sendHeartbeat() {
  Serial.print("HEARTBEAT:");
  Serial.print("TIME=");
  Serial.print(millis() / 1000);
  Serial.print(",MEMORY=");
  Serial.print(freeMemory());
  Serial.println();
}

// Function to get free memory (useful for debugging)
int freeMemory() {
  extern int __heap_start, *__brkval;
  int v;
  return (int) &v - (__brkval == 0 ? (int) &__heap_start : (int) __brkval);
}

/*
 * Communication Protocol:
 * 
 * From Flutter App to Arduino:
 * - CONNECT     - Establish connection
 * - DISCONNECT  - Disconnect
 * - PING        - Test connection
 * - STATUS      - Request status
 * - HELLO       - Greeting
 * - SCAN        - Scan for devices
 * 
 * From Arduino to Flutter App:
 * - ARDUINO_READY           - Initial ready signal
 * - CONNECTED               - Connection established
 * - DISCONNECTED            - Connection terminated
 * - PONG                    - Response to PING
 * - HEARTBEAT:TIME=123,MEMORY=1234 - Regular heartbeat
 * - ACK: [command]          - Acknowledge received command
 * - ERROR: [message]        - Error messages
 * - === STATUS ===          - Status information
 * - SCAN_START              - Scan started
 * - SCAN_RESULT: [device]   - Scan result
 * - SCAN_COMPLETE           - Scan finished
 */ 