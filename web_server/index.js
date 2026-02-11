const server_version = "1.02"

const WebSocket = require("ws")
const server = new WebSocket.Server({ port: 82 })

const history_file_path = "./history.json"
const history_size = 100
let message_history = []

const commands = {
    "say": {
        func: say,
        desc: "Sends a server message to the chat room.",
    },
    "save": {
        func: save_history,
        desc: "Saves the chat history to a file. (unimplemented)",
    },
    "load": {
        func: load_history,
        desc: "Loads a chat history file. (unimplemented)",
    },
    "clear": {
        func: clear_history,
        desc: "Clears the chat history (does not effect saved history).",
    },
    "help": {
        func: show_help,
        desc: "Displays all chat commands.",
    },
}

function get_date_time() {
    return Math.floor(Date.now() / 1000)
}

// Socket events
server.on("connection", socket => {
    // Welcome message
    console.log("User connected")
    socket.send(server_message(`You have connected successfully! (server version: ${server_version})`))
    
    // Send message history
    for (let i = 0; i < message_history.length; i++) {
        socket.send(message_history[i])
    }

    // User message event
    socket.on("message", msg => {
        // Server commands
        // We need to first convert from a utf8_buffer
        let msg_readable = JSON.parse(msg)
        let m = msg_readable["message"]

        // Don't send anything if message is empty
        if (!m) return

        // If user is attempting a command
        if (m.startsWith("/")) {
            // Get command and args
            let msg_command = m.toLowerCase().replace("/","").split(" ")[0]
            let args = m.split(" ").slice(1)

            // If we find a matching command...
            if (Object.keys(commands).includes(msg_command)) {
                // Send server message
                let response = commands[msg_command].func(args)
                if (response && JSON.parse(response)["message"]) socket.send(response)
            }
            // If we don't...
            else {
                socket.send(server_message(`"/${msg_command}" is not a valid command`))
            }

            // End here, don't broadcast user message
            return
        }

        // Append history
        msg_readable["time"] = get_date_time()
        msg = JSON.stringify(msg_readable)
        console.log(msg)
        message_history.push(msg)

        // Enforce history max size
        while (message_history.length >= history_size) {
            message_history.shift()
        }

        // broadcast message to everyone
        server.clients.forEach(c => c.send(msg))
    })
})

function server_message(message = "") {
    return JSON.stringify({
        "username": "System",
        "avatar": -1,
        "message": message
    })
}

function save_history(args) {
    // const fs = require('fs')
    // fs.writeFile(history_file_path, JSON.stringify(message_history, null, 2), (err) => {
    //     if (err) {
    //         console.log("Error writing file: ", err)
    //     } else {
    //         console.log(`The chat history has been saved to ${history_file_path}`)
    //     }
    // })
    return server_message("This function is not yet implemented!")
}

function load_history(args) {
    return server_message("This function is not yet implemented!")
}

function clear_history(args) {
    message_history = []
    return server_message("Chat history has been cleared. (reconnect to clear it locally)")
}

function say(args) {
    if (args.length <= 0)
        return server_message("You must include a message with this command.")

    let msg = server_message(args.join(" "))

    server.clients.forEach(c => c.send(msg))
    return
}

function show_help(args) {
    let msg = "[br]"
    Object.keys(commands).forEach((com) => {
        msg += `[color=#ff00ff]/${com}[/color]: ${commands[com].desc}[br]`
    })
    return server_message(msg)
}

console.log("Server has started!")
