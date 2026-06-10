--!strict

const BufferTypes = require(script.Parent["Buffer Common"])

export type BufferReader = {
	Offset: number,
	Endian: BufferTypes.Endian,
	Buffer: buffer,
	ReversingBuffer: buffer,
	ReadFixed: (self: BufferReader, Kind: BufferTypes.ReadKind) -> number,
	ReadString: (self: BufferReader, Length: number) -> string,
	ReadBuffer: (self: BufferReader, Length: number) -> buffer,
	Skip: (self: BufferReader, Length: number) -> ()
}


const function CopyReverse16(self: BufferReader)
	buffer.writeu8(self.ReversingBuffer, 1, buffer.readu8(self.Buffer, self.Offset))
	buffer.writeu8(self.ReversingBuffer, 0, buffer.readu8(self.Buffer, self.Offset + 1))
end

const function CopyReverse32(self: BufferReader)
	buffer.writeu8(self.ReversingBuffer, 3, buffer.readu8(self.Buffer, self.Offset))
	buffer.writeu8(self.ReversingBuffer, 2, buffer.readu8(self.Buffer, self.Offset + 1))
	buffer.writeu8(self.ReversingBuffer, 1, buffer.readu8(self.Buffer, self.Offset + 2))
	buffer.writeu8(self.ReversingBuffer, 0, buffer.readu8(self.Buffer, self.Offset + 3))
end

const function CopyReverse64(self: BufferReader)
	buffer.writeu8(self.ReversingBuffer, 7, buffer.readu8(self.Buffer, self.Offset))
	buffer.writeu8(self.ReversingBuffer, 6, buffer.readu8(self.Buffer, self.Offset + 1))
	buffer.writeu8(self.ReversingBuffer, 5, buffer.readu8(self.Buffer, self.Offset + 2))
	buffer.writeu8(self.ReversingBuffer, 4, buffer.readu8(self.Buffer, self.Offset + 3))
	buffer.writeu8(self.ReversingBuffer, 3, buffer.readu8(self.Buffer, self.Offset + 4))
	buffer.writeu8(self.ReversingBuffer, 2, buffer.readu8(self.Buffer, self.Offset + 5))
	buffer.writeu8(self.ReversingBuffer, 1, buffer.readu8(self.Buffer, self.Offset + 6))
	buffer.writeu8(self.ReversingBuffer, 0, buffer.readu8(self.Buffer, self.Offset + 7))
end

const function BufferReadFixed(self: BufferReader, Kind: BufferTypes.ReadKind): number
	local Data: number
	if Kind == "U8" then
		Data = buffer.readu8(self.Buffer, self.Offset)
		self.Offset += 1
	elseif Kind == "U16" then
		if self.Endian == "BIG" then
			CopyReverse16(self)
			Data = buffer.readu16(self.ReversingBuffer, 0)
		else
			Data = buffer.readu16(self.Buffer, self.Offset)
		end
		self.Offset += 2
	elseif Kind == "U32" then
		if self.Endian == "BIG" then
			CopyReverse32(self)
			Data = buffer.readu32(self.ReversingBuffer, 0)
		else
			Data = buffer.readu32(self.Buffer, self.Offset)
		end
		self.Offset += 4
	elseif Kind == "I8" then
		Data = buffer.readi8(self.Buffer, self.Offset)
		self.Offset += 1
	elseif Kind == "I16" then
		if self.Endian == "BIG" then
			CopyReverse16(self)
			Data = buffer.readi16(self.ReversingBuffer, 0)
		else
			Data = buffer.readi16(self.Buffer, self.Offset)
		end
		self.Offset += 2
	elseif Kind == "I32" then
		if self.Endian == "BIG" then
			CopyReverse32(self)
			Data = buffer.readi32(self.ReversingBuffer, 0)
		else
			Data = buffer.readi32(self.Buffer, self.Offset)
		end
		self.Offset += 4
	elseif Kind == "F32" then
		if self.Endian == "BIG" then
			CopyReverse32(self)
			Data = buffer.readf32(self.ReversingBuffer, 0)
		else
			Data = buffer.readf32(self.Buffer, self.Offset)
		end
		self.Offset += 4
	elseif Kind == "F64" then
		if self.Endian == "BIG" then
			CopyReverse64(self)
			Data = buffer.readf64(self.ReversingBuffer, 0)
		else
			Data = buffer.readf64(self.Buffer, self.Offset)
		end
		self.Offset += 8
	else
		error(`Unsupported kind {Kind}`)
	end
	return Data
end

const function BufferReadString(self: BufferReader, Length: number): string
	const Data = buffer.readstring(self.Buffer, self.Offset, Length)
	self.Offset += Length
	return Data
end

const function BufferReadBuffer(self: BufferReader, Length: number): buffer
	const Data = buffer.create(Length)
	buffer.copy(Data, 0, self.Buffer, self.Offset, Length)
	self.Offset += Length
	return Data
end

const function BufferSkip(self: BufferReader, Length: number)
	self.Offset += Length
end

const function Encapsulate(Buffer: buffer): BufferReader
	return {
		Offset = 0,
		Endian = "LITTLE",
		Buffer = Buffer,
		ReversingBuffer = buffer.create(8),
		ReadFixed = BufferReadFixed,
		ReadString = BufferReadString,
		ReadBuffer = BufferReadBuffer,
		Skip = BufferSkip
	}
end

return Encapsulate