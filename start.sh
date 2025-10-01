#!/bin/bash

echo "🚀 Lab1 Development Server"
echo "=========================="

# Cài đặt fswatch nếu chưa có (cho macOS)
if ! command -v fswatch &> /dev/null; then
    echo "📦 Installing fswatch..."
    if command -v brew &> /dev/null; then
        brew install fswatch
    else
        echo "❌ Please install Homebrew first: https://brew.sh"
        exit 1
    fi
fi

# Kill tất cả processes cũ
echo "🔪 Cleaning up old processes..."
for port in {8080..8090}; do
    pid=$(lsof -ti:$port 2>/dev/null)
    if [ ! -z "$pid" ]; then
        kill -9 $pid 2>/dev/null
    fi
done

# Function để start app
start_app() {
    echo "🚀 Starting Spring Boot..."
    ./mvnw spring-boot:run > app.log 2>&1 &
    APP_PID=$!

    # Đợi app sẵn sàng
    echo "⏳ Waiting for app to start..."
    for i in {1..30}; do
        if curl -s http://localhost:8080/poly/hello > /dev/null 2>&1; then
            echo "✅ App ready!"
            break
        fi
        sleep 1
    done
}

# Function để restart app
restart_app() {
    echo "🔄 Changes detected! Restarting..."

    # Kill app hiện tại
    if [ ! -z "$APP_PID" ]; then
        kill $APP_PID 2>/dev/null
        wait $APP_PID 2>/dev/null
    fi

    # Compile và restart
    ./mvnw compile -q
    if [ $? -eq 0 ]; then
        start_app
        echo "✅ Restarted! Refresh browser to see changes."
        # Tự động refresh browser (nếu có thể)
        osascript -e 'tell application "System Events" to keystroke "r" using command down' 2>/dev/null || true
    else
        echo "❌ Compilation failed!"
    fi
}

# Cleanup khi thoát
cleanup() {
    echo ""
    echo "🛑 Shutting down..."
    if [ ! -z "$APP_PID" ]; then
        kill $APP_PID 2>/dev/null
    fi
    for port in {8080..8090}; do
        pid=$(lsof -ti:$port 2>/dev/null)
        if [ ! -z "$pid" ]; then
            kill -9 $pid 2>/dev/null
        fi
    done
    echo "👋 Goodbye!"
}
trap cleanup EXIT

# Compile ban đầu
echo "🧹 Initial compile..."
./mvnw clean compile -q

# Start app
start_app

# Tự động mở browser
echo "🌐 Opening browser..."
sleep 2
open "http://localhost:8080/poly/hello"

echo ""
echo "📱 Application URLs:"
echo "   • Home: http://localhost:8080/poly/hello"
echo "   • Login: http://localhost:8080/login/form"
echo "   • Calculator: http://localhost:8080/rectangle/form"
echo ""
echo "🔥 Auto-reload enabled!"
echo "   • Edit files and save → Auto restart + refresh"
echo "   • Press Ctrl+C to stop"
echo ""
echo "👀 Watching for changes..."
echo "=========================="

# Watch files và auto restart
fswatch -e ".*" -i "\\.java$" -i "\\.html$" -i "\\.css$" -i "\\.properties$" \
    src/main/java src/main/resources | while read file; do
    echo "📝 Changed: $(basename "$file")"
    restart_app
done
