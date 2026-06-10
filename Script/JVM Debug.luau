--!strict
const HttpService = game:GetService("HttpService")

const BufferReader = require(script.Parent["Buffer Reader"])
const BufferCommon = require(script.Parent["Buffer Common"])

export type DebugServer = {
	WaitForReady: () -> (),

	SubscribeCommand: ((Server: DebugServer, Reader: BufferReader.BufferReader, ID: number, Flags: number, CommandSet: number, Command: number) -> boolean?) -> (),
	SubscribeReply: ((Server: DebugServer, Reader: BufferReader.BufferReader, ID: number, Flags: number, ErrorCode: number) -> boolean?) -> (),
	
	SendCommand: (
		self: DebugServer,
		ID: number, Flags: number, CommandSet: number, Command: number, Data: buffer?
	) -> (),
	SendReply: (
		self: DebugServer,
		ID: number, Flags: number, ErrorCode: number, Data: buffer?
	) -> ()	
}

const function CreateDebugServer()
	const Client = HttpService:CreateWebStreamClient(
		Enum.WebStreamClientType.WebSocket,
		{ Url = "ws://localhost:5006/listen/5005" }
	)
	
	local Handshake: boolean
	const function ResetReady()
		Handshake = false
	end
	ResetReady()
	
	const function WaitForReady()
		while not Handshake do
			task.wait()
		end
	end

	const CommandSubscribers = {}
	const function SubscribeCommand(
		Subscriber: (Server: DebugServer, Reader: BufferReader.BufferReader, ID: number, Flags: number, CommandSet: number, Command: number) -> boolean?
	)
		CommandSubscribers[Subscriber] = true
	end

	const ReplySubscribers = {}
	const function SubscribeReply(
		Subscriber: (Server: DebugServer, Reader: BufferReader.BufferReader, ID: number, Flags: number, ErrorCode: number) -> boolean?
	)
		ReplySubscribers[Subscriber] = true
	end

	const function SendCommand(
		self: DebugServer,
		ID: number, Flags: number, CommandSet: number, Command: number, Data: buffer?
	)
		const Message = buffer.create(11 + (if Data then buffer.len(Data) else 0))
		buffer.writeu32(Message, 0, buffer.len(Message))
		BufferCommon.Reverse32(Message, 0)
		buffer.writeu32(Message, 4, ID)
		BufferCommon.Reverse32(Message, 4)
		buffer.writeu8(Message, 8, Flags)
		buffer.writeu8(Message, 9, CommandSet)
		buffer.writeu8(Message, 10, Command)
		if Data then
			buffer.copy(Message, 11, Data, 0, buffer.len(Data))
		end
		Client:Send(buffer.tostring(Message))
	end
	
	const function SendReply(
		self: DebugServer,
		ID: number, Flags: number, ErrorCode: number, Data: buffer?
	)
		const Message = buffer.create(11 + (if Data then buffer.len(Data) else 0))
		buffer.writeu32(Message, 0, buffer.len(Message))
		BufferCommon.Reverse32(Message, 0)
		buffer.writeu32(Message, 4, ID)
		BufferCommon.Reverse32(Message, 4)
		buffer.writeu8(Message, 8, bit32.bor(Flags, 0x80))
		buffer.writeu16(Message, 9, ErrorCode)
		BufferCommon.Reverse16(Message, 9)
		if Data then
			buffer.copy(Message, 11, Data, 0, buffer.len(Data))
		end
		Client:Send(buffer.tostring(Message))
	end

	const Server: DebugServer = {
		WaitForReady = WaitForReady,
		SubscribeCommand = SubscribeCommand,
		SubscribeReply = SubscribeReply,
		SendCommand = SendCommand,
		SendReply = SendReply
	}
	
	const function WSClientOpened(ResponseStatusCode: number, Headers: string)
		ResetReady()
	end

	Client.Opened:Connect(WSClientOpened)

	local Withholding = ""
	local RequiredSize = 14
	const function ProcessWithholding()
		if not Handshake then
			if string.sub(Withholding, 1, 14) == "JDWP-Handshake" then
				Handshake = true
				Client:Send("JDWP-Handshake")
				RequiredSize = 4
				Withholding = string.sub(Withholding, 15)
			else
				ResetReady()
			end
		elseif RequiredSize == 4 then
			const Reader = BufferReader(buffer.fromstring(string.sub(Withholding, 1, 4)))
			Reader.Endian = "BIG"
			RequiredSize = Reader:ReadFixed("U32")
		else
			const Reader = BufferReader(buffer.fromstring(Withholding))
			Reader.Endian = "BIG"
			const Length = Reader:ReadFixed("U32")
			Withholding = string.sub(Withholding, Length + 1)
			const ID = Reader:ReadFixed("U32")
			const Flags = Reader:ReadFixed("U8")
			if bit32.band(Flags, 0x80) ~= 0 then
				const ErrorCode = Reader:ReadFixed("U16")
				for Subscriber, _ in ReplySubscribers do
					const Remove = Subscriber(Server, Reader, ID, Flags, ErrorCode)
					if Remove then
						ReplySubscribers[Subscriber] = nil
					end
				end
			else
				const CommandSet = Reader:ReadFixed("U8")
				const Command = Reader:ReadFixed("U8")
				for Subscriber, _ in CommandSubscribers do
					const Remove = Subscriber(Server, Reader, ID, Flags, CommandSet, Command)
					if Remove then
						CommandSubscribers[Subscriber] = nil
					end
				end
			end
			RequiredSize = 4
		end
	end

	const function WSClientMessage(Message: string)
		Withholding ..= Message
		while #Withholding >= RequiredSize do
			ProcessWithholding()
		end
	end

	Client.MessageReceived:Connect(WSClientMessage)

	const function WSClientError(ResponseStatusCode: number, ErrorMessage: string): ()
		ResetReady()
		warn("ERROR", ErrorMessage)
		error("Reestablish")
	end

	Client.Error:Connect(WSClientError)

	const function WSClientClosed(): ()
		ResetReady()
		error("Reestablish")
	end

	Client.Closed:Connect(WSClientClosed)
	return Server
end

return CreateDebugServer