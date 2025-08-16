/*
 * Urban Lift EV - Arduino Vehicle Controller
 * Communicates with Flutter mobile app via USB Serial
 * 
 * Features:
 * - Serial communication with mobile app
 * - Vehicle control commands (forward, reverse, left, right, stop)
 * - Throttle control (0-100%)
 * - Status reporting (speed, battery, sensors)
 * - Emergency stop functionality
 */

// Pin definitions for motor control
#define MOTOR_A_FWD 5    // Motor A forward
#define MOTOR_A_REV 6    // Motor A reverse
#define MOTOR_B_FWD 9    // Motor B forward
#define MOTOR_B_REV 10   // Motor B reverse

// Pin definitions for sensors
#define BATTERY_PIN A0   // Battery voltage sensor
#define SPEED_SENSOR 2   // Speed sensor (hall effect)
#define EMERGENCY_STOP 3 // Emergency stop button

// Pin definitions for status LEDs
#define STATUS_LED 13    // Status indicator LED
#define USB_LED 12       // USB connection LED

// Control variables
int throttle = 0;        // Throttle level (0-100)
int currentSpeed = 0;    // Current speed in km/h
int batteryLevel = 75;   // Battery level (0-100)
String currentDirection = "STOP"; // Current direction
bool isConnected = false; // USB connection status
bool emergencyStop = false; // Emergency stop flag

// Timing variables
unsigned long lastSpeedUpdate = 0;
unsigned long lastStatusUpdate = 0;
unsigned long speedPulseCount = 0;

// Communication variables
String inputString = "";     // String to hold incoming data
bool stringComplete = false; // Whether the string is complete

void setup() {
  // Initialize serial communication
  Serial.begin(9600);
  Serial.println("ARDUINO_VEHICLE_CONTROLLER_READY");
  
  // Initialize motor control pins
  pinMode(MOTOR_A_FWD, OUTPUT);
  pinMode(MOTOR_A_REV, OUTPUT);
  pinMode(MOTOR_B_FWD, OUTPUT);
  pinMode(MOTOR_B_REV, OUTPUT);
  
  // Initialize sensor pins
  pinMode(BATTERY_PIN, INPUT);
  pinMode(SPEED_SENSOR, INPUT_PULLUP);
  pinMode(EMERGENCY_STOP, INPUT_PULLUP);
  
  // Initialize LED pins
  pinMode(STATUS_LED, OUTPUT);
  pinMode(USB_LED, OUTPUT);
  
  // Initialize interrupts
  attachInterrupt(digitalPinToInterrupt(SPEED_SENSOR), speedPulse, RISING);
  attachInterrupt(digitalPinToInterrupt(EMERGENCY_STOP), emergencyStopHandler, FALLING);
  
  // Initial LED states
  digitalWrite(STATUS_LED, HIGH);
  digitalWrite(USB_LED, LOW);
  
  // Stop all motors initially
  stopMotors();
}

void loop() {
  // Handle serial communication
  handleSerialCommunication();
  
  // Update sensors and status
  updateSensors();
  
  // Send status updates every 500ms
  if (millis() - lastStatusUpdate > 500) {
    sendStatusUpdate();
    lastStatusUpdate = millis();
  }
  
  // Update speed calculation every 100ms
  if (millis() - lastSpeedUpdate > 100) {
    calculateSpeed();
    lastSpeedUpdate = millis();
  }
  
  // Handle emergency stop
  if (emergencyStop) {
    stopMotors();
    currentDirection = "STOP";
    throttle = 0;
    emergencyStop = false; // Reset after handling
  }
  
  // Blink status LED to show activity
  if (millis() % 1000 < 500) {
    digitalWrite(STATUS_LED, HIGH);
  } else {
    digitalWrite(STATUS_LED, LOW);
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
  // Acknowledge command received
  Serial.print("ACK: ");
  Serial.println(command);
  
  // Parse command
  if (command.startsWith("DIR:")) {
    handleDirectionCommand(command.substring(4));
  }
  else if (command.startsWith("THROTTLE:")) {
    handleThrottleCommand(command.substring(9));
  }
  else if (command.startsWith("MODE:")) {
    handleModeCommand(command.substring(5));
  }
  else if (command.startsWith("STATUS")) {
    sendDetailedStatus();
  }
  else if (command.startsWith("CONNECT")) {
    handleConnectCommand();
  }
  else if (command.startsWith("DISCONNECT")) {
    handleDisconnectCommand();
  }
  else if (command.startsWith("PING")) {
    Serial.println("PONG");
  }
  else {
    Serial.print("ERROR: Unknown command - ");
    Serial.println(command);
  }
}

void handleDirectionCommand(String direction) {
  direction.toUpperCase();
  
  if (direction == "FORWARD") {
    moveForward();
    currentDirection = "FORWARD";
  }
  else if (direction == "REVERSE") {
    moveReverse();
    currentDirection = "REVERSE";
  }
  else if (direction == "LEFT") {
    turnLeft();
    currentDirection = "LEFT";
  }
  else if (direction == "RIGHT") {
    turnRight();
    currentDirection = "RIGHT";
  }
  else if (direction == "STOP") {
    stopMotors();
    currentDirection = "STOP";
  }
  else {
    Serial.print("ERROR: Invalid direction - ");
    Serial.println(direction);
  }
}

void handleThrottleCommand(String throttleStr) {
  int newThrottle = throttleStr.toInt();
  
  if (newThrottle >= 0 && newThrottle <= 100) {
    throttle = newThrottle;
    applyThrottle();
    Serial.print("THROTTLE_SET: ");
    Serial.println(throttle);
  } else {
    Serial.println("ERROR: Invalid throttle value (0-100)");
  }
}

void handleModeCommand(String mode) {
  mode.toUpperCase();
  
  if (mode == "MANUAL") {
    Serial.println("MODE: MANUAL");
  }
  else if (mode == "AUTONOMOUS") {
    Serial.println("MODE: AUTONOMOUS");
  }
  else {
    Serial.print("ERROR: Invalid mode - ");
    Serial.println(mode);
  }
}

void handleConnectCommand() {
  isConnected = true;
  digitalWrite(USB_LED, HIGH);
  Serial.println("CONNECTED");
}

void handleDisconnectCommand() {
  isConnected = false;
  digitalWrite(USB_LED, LOW);
  stopMotors();
  Serial.println("DISCONNECTED");
}

// Motor control functions
void moveForward() {
  int speed = map(throttle, 0, 100, 0, 255);
  analogWrite(MOTOR_A_FWD, speed);
  analogWrite(MOTOR_B_FWD, speed);
  analogWrite(MOTOR_A_REV, 0);
  analogWrite(MOTOR_B_REV, 0);
}

void moveReverse() {
  int speed = map(throttle, 0, 100, 0, 255);
  analogWrite(MOTOR_A_REV, speed);
  analogWrite(MOTOR_B_REV, speed);
  analogWrite(MOTOR_A_FWD, 0);
  analogWrite(MOTOR_B_FWD, 0);
}

void turnLeft() {
  int speed = map(throttle, 0, 100, 0, 255);
  analogWrite(MOTOR_A_REV, speed);
  analogWrite(MOTOR_B_FWD, speed);
  analogWrite(MOTOR_A_FWD, 0);
  analogWrite(MOTOR_B_REV, 0);
}

void turnRight() {
  int speed = map(throttle, 0, 100, 0, 255);
  analogWrite(MOTOR_A_FWD, speed);
  analogWrite(MOTOR_B_REV, speed);
  analogWrite(MOTOR_A_REV, 0);
  analogWrite(MOTOR_B_FWD, 0);
}

void stopMotors() {
  analogWrite(MOTOR_A_FWD, 0);
  analogWrite(MOTOR_A_REV, 0);
  analogWrite(MOTOR_B_FWD, 0);
  analogWrite(MOTOR_B_REV, 0);
}

void applyThrottle() {
  // Apply current throttle to current direction
  if (currentDirection == "FORWARD") {
    moveForward();
  }
  else if (currentDirection == "REVERSE") {
    moveReverse();
  }
  else if (currentDirection == "LEFT") {
    turnLeft();
  }
  else if (currentDirection == "RIGHT") {
    turnRight();
  }
  // If STOP, motors remain stopped
}

// Sensor functions
void updateSensors() {
  // Read battery level
  int batteryRaw = analogRead(BATTERY_PIN);
  batteryLevel = map(batteryRaw, 0, 1023, 0, 100);
  
  // Ensure battery level is within bounds
  batteryLevel = constrain(batteryLevel, 0, 100);
}

void calculateSpeed() {
  // Calculate speed based on pulse count
  // Assuming 20 pulses per revolution and wheel circumference of 0.5m
  float wheelCircumference = 0.5; // meters
  float pulsesPerRevolution = 20.0;
  
  float distance = (speedPulseCount * wheelCircumference) / pulsesPerRevolution;
  currentSpeed = (distance * 36) / 0.1; // Convert to km/h (0.1s interval)
  
  // Reset pulse count
  speedPulseCount = 0;
}

void speedPulse() {
  speedPulseCount++;
}

void emergencyStopHandler() {
  emergencyStop = true;
}

// Communication functions
void sendStatusUpdate() {
  Serial.print("STATUS:");
  Serial.print("SPEED=");
  Serial.print(currentSpeed);
  Serial.print(",BATTERY=");
  Serial.print(batteryLevel);
  Serial.print(",DIRECTION=");
  Serial.print(currentDirection);
  Serial.print(",THROTTLE=");
  Serial.print(throttle);
  Serial.print(",CONNECTED=");
  Serial.print(isConnected ? "1" : "0");
  Serial.println();
}

void sendDetailedStatus() {
  Serial.println("=== DETAILED STATUS ===");
  Serial.print("Speed: ");
  Serial.print(currentSpeed);
  Serial.println(" km/h");
  Serial.print("Battery: ");
  Serial.print(batteryLevel);
  Serial.println("%");
  Serial.print("Direction: ");
  Serial.println(currentDirection);
  Serial.print("Throttle: ");
  Serial.print(throttle);
  Serial.println("%");
  Serial.print("Connected: ");
  Serial.println(isConnected ? "Yes" : "No");
  Serial.print("Emergency Stop: ");
  Serial.println(emergencyStop ? "Active" : "Inactive");
  Serial.println("=====================");
} 