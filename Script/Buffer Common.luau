export type ReadKind = "U8" | "U16" | "U32" | "I8" | "I16" | "I32" | "F32" | "F64"
export type Endian = "LITTLE" | "BIG"

const function Reverse16(Buffer: buffer, Offset: number)
	const A = buffer.readu8(Buffer, Offset)
	buffer.writeu8(Buffer, Offset, buffer.readu8(Buffer, Offset + 1))
	buffer.writeu8(Buffer, Offset + 1, A)
end

const function Reverse32(Buffer: buffer, Offset: number)
	const A = buffer.readu8(Buffer, Offset)
	buffer.writeu8(Buffer, Offset, buffer.readu8(Buffer, Offset + 3))
	buffer.writeu8(Buffer, Offset + 3, A)
	const B = buffer.readu8(Buffer, Offset + 1)
	buffer.writeu8(Buffer, Offset + 1, buffer.readu8(Buffer, Offset + 2))
	buffer.writeu8(Buffer, Offset + 2, B)
end

return {
	Reverse16 = Reverse16,
	Reverse32 = Reverse32
	
}