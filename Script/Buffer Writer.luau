--!strict

const BufferTypes = require(script.Parent["Buffer Common"])

export type BufferWriter = {
	Buffer: buffer,
	Offset: number,
	Endian: BufferTypes.Endian,

	WriteFixed: (self: BufferWriter, Type: BufferTypes.ReadKind, Value: number) -> (),
	WriteString: (self: BufferWriter, String: string) -> (),
	WriteBuffer: (self: BufferWriter, Buffer: buffer) -> (),
	AsBuffer: (self: BufferWriter) -> buffer
}

const function ExpandBuffer(Buffer: buffer, NewCapacity: number, Align: number): buffer
	if NewCapacity <= buffer.len(Buffer) then
		return Buffer
	end
	const NewBuffer = buffer.create(math.ceil(NewCapacity / Align) * Align)
	buffer.copy(NewBuffer, 0, Buffer, 0, buffer.len(Buffer))
	return NewBuffer	
end

const function BufferWriteFixed(self: BufferWriter, Type: BufferTypes.ReadKind, Value: number)
	if Type == "U8" then
		self.Buffer = ExpandBuffer(self.Buffer, self.Offset + 1, 16)
		buffer.writeu8(self.Buffer, self.Offset, Value)
		self.Offset += 1
	elseif Type == "I8" then
		self.Buffer = ExpandBuffer(self.Buffer, self.Offset + 1, 16)
		buffer.writei8(self.Buffer, self.Offset, Value)
		self.Offset += 1
	elseif Type == "U16" then
		self.Buffer = ExpandBuffer(self.Buffer, self.Offset + 2, 16)
		buffer.writeu16(self.Buffer, self.Offset, Value)
		if self.Endian == "BIG" then
			BufferTypes.Reverse16(self.Buffer, self.Offset)
		end
		self.Offset += 2
	elseif Type == "I32" then
		self.Buffer = ExpandBuffer(self.Buffer, self.Offset + 4, 16)
		buffer.writei32(self.Buffer, self.Offset, Value)
		if self.Endian == "BIG" then
			BufferTypes.Reverse32(self.Buffer, self.Offset)
		end
		self.Offset += 4
	elseif Type == "U32" then
		self.Buffer = ExpandBuffer(self.Buffer, self.Offset + 4, 16)
		buffer.writeu32(self.Buffer, self.Offset, Value)
		if self.Endian == "BIG" then
			BufferTypes.Reverse32(self.Buffer, self.Offset)
		end
		self.Offset += 4
	else
		error(Type)
	end
end

const function BufferWriteString(self: BufferWriter, String: string)
	self.Buffer = ExpandBuffer(self.Buffer, self.Offset + #String, 16)
	buffer.writestring(self.Buffer, self.Offset, String)
	self.Offset += #String
end

const function BufferWriteBuffer(self: BufferWriter, Buffer: buffer)
	const Length = buffer.len(Buffer)
	self.Buffer = ExpandBuffer(self.Buffer, self.Offset + Length, 16)
	buffer.copy(self.Buffer, self.Offset, Buffer, 0, Length)
	self.Offset += Length
end

const function BufferAsBuffer(self: BufferWriter): buffer
	if self.Offset == buffer.len(self.Buffer) then
		return self.Buffer
	end
	const Copy = buffer.create(self.Offset)
	buffer.copy(Copy, 0, self.Buffer, 0, self.Offset)
	return Copy
end

const function Create(InitialCapacity: number): BufferWriter
	return {
		Buffer = buffer.create(InitialCapacity),
		Offset = 0,
		Endian = "LITTLE",
		
		WriteFixed = BufferWriteFixed,
		WriteString = BufferWriteString,
		WriteBuffer = BufferWriteBuffer,
		AsBuffer = BufferAsBuffer
	}
end

return Create