--!strict
const Types = require(script.Parent.Types)
const CommonTypes = require(script.Parent["Common Types"])
const BufferCommon = require(script.Parent["Buffer Common"])
const BufferReader = require(script.Parent["Buffer Reader"])
const Bytecode = require(script.Parent.Bytecode)
const BytecodeTypes = require(script.Parent["Bytecode Types"])

export type DecodingError = CommonTypes.Subject & {}

const CONSTANT_Class = 7
const CONSTANT_Fieldref = 9
const CONSTANT_Methodref = 10
const CONSTANT_InterfaceMethodref = 11
const CONSTANT_String = 8
const CONSTANT_Integer = 3
const CONSTANT_Float = 4
const CONSTANT_Long = 5
const CONSTANT_Double = 6
const CONSTANT_NameAndType = 12
const CONSTANT_Utf8 = 1
const CONSTANT_MethodHandle = 15
const CONSTANT_MethodType = 16
const CONSTANT_Dynamic = 17
const CONSTANT_InvokeDynamic = 18
const CONSTANT_Module = 19
const CONSTANT_Package = 20

const ITEM_Top = 0
const ITEM_Integer = 1
const ITEM_Float = 2
const ITEM_Null = 5
const ITEM_UninitializedThis = 6
const ITEM_Object = 7
const ITEM_Uninitialized = 8
const ITEM_Long = 4
const ITEM_Double = 3

const REF_getField = 1
const REF_getStatic = 2
const REF_putField = 3
const REF_putStatic = 4
const REF_invokeVirtual = 5
const REF_invokeStatic = 6
const REF_invokeSpecial = 7
const REF_newInvokeSpecial = 8
const REF_invokeInterface = 9

type ExpandingConstantInfo = { Tag: Types.ConstantPoolTag, [string]: Types.ConstantPoolInfo }

type IncompleteConstantEntry = {
	Entry: ExpandingConstantInfo,
	Field: string
}

const ClassFlagMapping: { Types.ClassFileAccessFlag } = {
	[0x0001] = "ACC_PUBLIC",
	[0x0010] = "ACC_FINAL",
	[0x0020] = "ACC_SUPER",
	[0x0200] = "ACC_INTERFACE",
	[0x0400] = "ACC_ABSTRACT",
	[0x1000] = "ACC_SYNTHETIC",
	[0x2000] = "ACC_ANNOTATION",
	[0x4000] = "ACC_ENUM",
	[0x8000] = "ACC_MODULE"
}

const FieldFlagMapping: { Types.FieldInfoAccessFlag } = {
	[0x0001] = "ACC_PUBLIC",
	[0x0002] = "ACC_PRIVATE",
	[0x0004] = "ACC_PROTECTED",
	[0x0008] = "ACC_STATIC",
	[0x0010] = "ACC_FINAL",
	[0x0040] = "ACC_VOLATILE",
	[0x0080] = "ACC_TRANSIENT",
	[0x1000] = "ACC_SYNTHETIC",
	[0x4000] = "ACC_ENUM"
}

const MethodFlagMapping: { Types.MethodInfoAccessFlag } = {
	[0x0001] = "ACC_PUBLIC",
	[0x0002] = "ACC_PRIVATE",
	[0x0004] = "ACC_PROTECTED",
	[0x0008] = "ACC_STATIC",
	[0x0010] = "ACC_FINAL",
	[0x0020] = "ACC_SYNCHRONIZED",
	[0x0040] = "ACC_BRIDGE",
	[0x0080] = "ACC_VARARGS",
	[0x0100] = "ACC_NATIVE",
	[0x0400] = "ACC_ABSTRACT",
	[0x0800] = "ACC_STRICT",
	[0x1000] = "ACC_SYNTHETIC"
}

const NestedClassFlagMapping: { Types.NestedClassAccessFlag } = {
	[0x0001] = "ACC_PUBLIC",
	[0x0002] = "ACC_PRIVATE",
	[0x0004] = "ACC_PROTECTED",
	[0x0008] = "ACC_STATIC",
	[0x0010] = "ACC_FINAL",
	[0x0200] = "ACC_INTERFACE",
	[0x0400] = "ACC_ABSTRACT",
	[0x1000] = "ACC_SYNTHETIC",
	[0x2000] = "ACC_ANNOTATION",
	[0x4000] = "ACC_ENUM"
}

const BaseTypes: { [string]: string } = {
	B = "byte",
	C = "char",
	D = "double",
	F = "float",
	I = "int",
	J = "long",
	S = "short",
	Z = "boolean"
}

const ReturnBaseTypes = table.clone(BaseTypes)
ReturnBaseTypes["V"] = "void"

const function VerifyUnqualifiedName(Name: string): boolean
	if #Name == 0 then
		return false
	end
	return not string.find(Name, "[%.;%[/]+")
end

const function VerifyUnqualifiedNameMethod(Name: string): boolean
	if #Name == 0 then
		return false
	end
	return not string.find(Name, "[%.;%[/<>]+")
end

const function VerifyBinaryName(BinaryName: string): boolean
	for _, Identifier in string.split(BinaryName, "/") do
		if not VerifyUnqualifiedName(Identifier) then return false end
	end
	return true
end

const function VerifyFieldDescriptor(Descriptor: string): boolean
	const First = string.sub(Descriptor, 1, 1)
	if First == "L" then
		if string.sub(Descriptor, #Descriptor) ~= ";" then
			return false
		end
		return VerifyBinaryName(string.sub(Descriptor, 2, #Descriptor - 1))
	elseif First == "[" then
		local Dimension = 1
		for I = 2, #Descriptor do
			if string.sub(Descriptor, I, I) == "[" then
				Dimension += 1
			else
				break
			end
		end
		if Dimension > 255 then
			return false
		end
		return VerifyFieldDescriptor(string.sub(Descriptor, Dimension + 1))
	else
		return not not BaseTypes[Descriptor]
	end
end

const function VerifyMethodDescriptor(Descriptor: string): boolean
	if string.sub(Descriptor, 1, 1) ~= "(" then
		return false
	end
	local Offset = 2
	local EndHit = false
	local CompleteEnd = false
	local ArrayCheck = false
	while Offset <= #Descriptor do
		const First = string.sub(Descriptor, Offset, Offset); Offset += 1
		if First == "L" then
			const _, Semicolon = string.find(Descriptor, ";", Offset)
			if not Semicolon then
				return false
			end
			if not VerifyBinaryName(string.sub(Descriptor, Offset, Semicolon - 1)) then
				return false
			end
			Offset = Semicolon + 1
			ArrayCheck = false
			CompleteEnd = true
		elseif First == "[" then
			local Dimension = 1
			while true do
				if Dimension > 255 then
					return false
				end
				if string.sub(Descriptor, Offset, Offset) == "[" then
					Dimension += 1
					Offset += 1
				else
					break
				end
			end
			ArrayCheck = true
		elseif First == ")" and (not (EndHit or ArrayCheck)) then
			CompleteEnd = false
			EndHit = true
		else
			const Base = if EndHit then ReturnBaseTypes else BaseTypes
			if not Base[First] then
				return false
			end
			ArrayCheck = false
			CompleteEnd = true
		end
	end
	return CompleteEnd and (not ArrayCheck)
end

const Branching: { [BytecodeTypes.OpcodeMnemonic]: boolean } = {
	jsr = true,
	jsr_w = true,
	goto = true,
	goto_w = true,
	ifeq = true,
	ifne = true,
	ifle = true,
	iflt = true,
	ifge = true,
	ifgt = true,
	ifnull = true,
	ifnonnull = true,
	if_icmpeq = true,
	if_icmpne = true,
	if_icmple = true,
	if_icmplt = true,
	if_icmpge = true,
	if_icmpgt = true,
	if_acmpeq = true,
	if_acmpne = true
}

const Loadable: { [Types.ConstantPoolTag]: boolean } = {
	CONSTANT_Integer = true,
	CONSTANT_Float = true,
	CONSTANT_Long = true,
	CONSTANT_Double = true,
	CONSTANT_Class = true,
	CONSTANT_String = true,
	CONSTANT_MethodHandle = true,
	CONSTANT_MethodType = true,
	CONSTANT_Dynamic = true
}

const function VerifyJavaVirtualMachineCode(
	MajorVersion: number,
	Code: buffer,
	MaxLocals: number,
	ConstantPool: { Types.ConstantPoolInfo },
	Endian: BufferCommon.Endian,
	ClassAttributes: { Types.AttributeInfo }
): { BytecodeTypes.Instruction }
	const Reader = BufferReader(Code)
	Reader.Endian = Endian
	const Instructions: { BytecodeTypes.Instruction } = {}
	while Reader.Offset < buffer.len(Code) do
		const BCI = Reader.Offset
		const Instruction = Bytecode.Decode(Reader)
		if Instruction.SubjectKind ~= "Instruction" then
			error("***")
		end
		const Instruction: BytecodeTypes.Instruction = Instruction :: BytecodeTypes.Instruction
		if
			MajorVersion >= 51 and
			(	Instruction.Opcode.Mnemonic == "jsr" or
				Instruction.Opcode.Mnemonic == "jsr_w" or 
				Instruction.Opcode.Mnemonic == "ret"
			) then
			error("***")
		elseif Instruction.Opcode.Mnemonic == "ldc" or Instruction.Opcode.Mnemonic == "ldc_w" then 
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Loadable[Entry.Tag] then
				error("***")
			end
			if Entry.Tag == "CONSTANT_Long" or Entry.Tag == "CONSTANT_Double" then
				error("***")
			end
			if Entry.Tag == "CONSTANT_Dynamic" then
				error("Compliance: see 4.9.1 of the JVMS 25")
			end
		elseif Instruction.Opcode.Mnemonic == "ldc2_w" then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if Entry.Tag ~= "CONSTANT_Long" and Entry.Tag ~= "CONSTANT_Double" then
				error("***")
			end
			if Entry.Tag == "CONSTANT_Dynamic" then
				error("Compliance: see 4.9.1 of the JVMS 25")
			end
		elseif
			Instruction.Opcode.Mnemonic == "getfield" or
			Instruction.Opcode.Mnemonic == "putfield" or
			Instruction.Opcode.Mnemonic == "getstatic" or
			Instruction.Opcode.Mnemonic == "putstatic"
		then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Entry or Entry.Tag ~= "CONSTANT_Fieldref" then
				error("***")
			end
		elseif Instruction.Opcode.Mnemonic == "invokevirtual" then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Entry or Entry.Tag ~= "CONSTANT_Methodref" then
				error("***")
			end
			if string.sub((Entry :: Types.ConstantPoolMethodrefInfo).NameAndType.Name.Value, 1, 1) == "<" then
				error("***")
			end
		elseif Instruction.Opcode.Mnemonic == "invokespecial" or Instruction.Opcode.Mnemonic == "invokestatic" then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if MajorVersion < 52 and ((not Entry) or Entry.Tag ~= "CONSTANT_Methodref") then
				error("***")
			elseif (not Entry) or (Entry.Tag ~= "CONSTANT_Methodref" and Entry.Tag ~= "CONSTANT_InterfaceMethodref") then
				error("***")	
			end
			local MethodName = (Entry :: Types.ConstantPoolRefCommon).NameAndType.Name.Value
			if string.sub(MethodName, 1, 1) == "<" then
				if Instruction.Opcode.Mnemonic == "invokestatic" then
					error("***")
				elseif MethodName ~= "<init>" then
					error("***")
				end
			end
		elseif Instruction.Opcode.Mnemonic == "invokeinterface" then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Entry or Entry.Tag ~= "CONSTANT_InterfaceMethodref" then
				error("***")
			end
			--warn("Compliance: see 4.9.1 of JVMS 25, invokeinterface count")
			if Instruction.Operands[3] ~= 0 then
				error("***")
			end
			if string.sub((Entry :: Types.ConstantPoolInterfaceMethodrefInfo).NameAndType.Name.Value, 1, 1) == "<" then
				error("***")
			end
		elseif Instruction.Opcode.Mnemonic == "invokedynamic" then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Entry or Entry.Tag ~= "CONSTANT_InvokeDynamic" then
				error("***")
			end
			if Instruction.Operands[2] ~= 0 then
				error("***")
			end
			local BootstrapMethodsAttribute: Types.BootstrapMethodsAttribute? = nil
			for _, Attribute in ClassAttributes do
				if Attribute.Name.Value == "BootstrapMethods" then
					BootstrapMethodsAttribute = Attribute :: Types.BootstrapMethodsAttribute
				end
			end
			if not BootstrapMethodsAttribute then
				error("***")
			end
			for _, Method in BootstrapMethodsAttribute.BootstrapMethods do
				const Reference = Method.BootstrapMethodRef.Reference
				if Reference.Tag == "CONSTANT_Methodref" or Reference.Tag == "CONSTANT_InterfaceMethodref" then
					const Reference = Reference :: Types.ConstantPoolMethodrefInfo
					if string.sub(Reference.NameAndType.Name.Value, 1, 1) == "<" then
						error("***")
					end
				end
			end
		elseif
			Instruction.Opcode.Mnemonic == "instanceof" or
			Instruction.Opcode.Mnemonic == "checkcast" or
			Instruction.Opcode.Mnemonic == "new" or
			Instruction.Opcode.Mnemonic == "anewarray" or
			Instruction.Opcode.Mnemonic == "multianewarray"
		then
			const Entry = ConstantPool[Instruction.Operands[1]]
			if not Entry or Entry.Tag ~= "CONSTANT_Class" then
				error("***")
			end
			if Instruction.Opcode.Mnemonic == "new" and string.sub((Entry :: Types.ConstantPoolClassInfo).Name.Value, 1, 1) == "[" then
				error("***")
			elseif Instruction.Opcode.Mnemonic == "multianewarray" then
				const _, Dimensions = string.gsub((Entry :: Types.ConstantPoolClassInfo).Name.Value, "%[", "")
				if Instruction.Operands[2] < 1 or Dimensions > Instruction.Operands[2] then
					error("***")
				end
				if Instruction.Operands[2] == 0 then
					error("***")
				end
			end
		elseif Instruction.Opcode.Mnemonic == "newarray" then
			local Type = Instruction.Operands[1]
			if not (Type >= 4 and Type <= 11) then
				error("***")
			end
		elseif
			Instruction.Opcode.Mnemonic == "iload" or
			Instruction.Opcode.Mnemonic == "fload" or
			Instruction.Opcode.Mnemonic == "aload" or
			Instruction.Opcode.Mnemonic == "istore" or
			Instruction.Opcode.Mnemonic == "fstore" or
			Instruction.Opcode.Mnemonic == "astore" or
			Instruction.Opcode.Mnemonic == "iinc" or
			Instruction.Opcode.Mnemonic == "ret"
		then
			if Instruction.Operands[1] > MaxLocals - 1 then
				error("***")
			end
		elseif
			Instruction.Opcode.Mnemonic == "lload" or
			Instruction.Opcode.Mnemonic == "dload" or
			Instruction.Opcode.Mnemonic == "lstore" or
			Instruction.Opcode.Mnemonic == "dstore"
		then
			if Instruction.Operands[1] > MaxLocals - 2 then
				error("***")
			end
		end
		Instructions[BCI] = Instruction
	end
	for BCI, Instruction in Instructions do
		if Branching[Instruction.Opcode.Mnemonic] and (not Instructions[BCI + Instruction.Operands[1]]) then
			error("***")
		end
	end
	return Instructions
end

const ModuleDisallowed = {
	EnclosingMethod = true,
	BootstrapMethods = true,
	NestHost = true,
	NestMembers = true,
	Record = true,
	PermittedSubclasses = true,
	Synthetic = true,
	Deprecated = true,
	Signature = true,
	RuntimeVisibleTypeAnnotations = true,
	RuntimeInvisibleTypeAnnotations = true
}

const function Decode(ClassData: buffer): Types.ClassFile | DecodingError
	const Reader = BufferReader(ClassData)
	const Magic = Reader:ReadFixed("U32")
	if Magic == 0xBEBAFECA then
		Reader.Endian = "BIG"
	elseif Magic ~= 0xCAFEBABE then
		error("***")
	end
	const Minor, Major = Reader:ReadFixed("U16"), Reader:ReadFixed("U16")
	if Major > 69 then
		error("***")
	end
	const ConstantPoolCount = Reader:ReadFixed("U16")
	const ConstantPool: { Types.ConstantPoolInfo } = {}
	const ConstantPoolReferencing: { { IncompleteConstantEntry } } = {}
	
	const function AddIncomplete(Entry: IncompleteConstantEntry, For: number)
		local IncompleteEntryTable: { IncompleteConstantEntry } = ConstantPoolReferencing[For]
		if not IncompleteEntryTable then
			IncompleteEntryTable = {}
			ConstantPoolReferencing[For] = IncompleteEntryTable
		end
		table.insert(IncompleteEntryTable,Entry)
	end
	
	local SkipNext = false
	for I = 1, ConstantPoolCount - 1 do
		if SkipNext then
			SkipNext = false
			continue
		end
		const TagNumeric = Reader:ReadFixed("U8")
		if TagNumeric == CONSTANT_Class then
			const Name = Reader:ReadFixed("U16")
			const NameEntry = ConstantPool[Name]
			local Entry = {
				Tag = "CONSTANT_Class",
				Name = NameEntry
			}
			ConstantPool[I] = Entry
			if not NameEntry then
				AddIncomplete({ Entry = Entry, Field = "Name" }, Name)
			end
		elseif TagNumeric == CONSTANT_Fieldref then
			const Class = Reader:ReadFixed("U16")
			const NameAndType = Reader:ReadFixed("U16")
			const ClassEntry = ConstantPool[Class]
			const NameAndTypeEntry = ConstantPool[NameAndType]
			local Entry = {
				Tag = "CONSTANT_Fieldref",
				Class = ClassEntry,
				NameAndType = NameAndTypeEntry
			}
			ConstantPool[I] = Entry
			if not ClassEntry then
				AddIncomplete({ Entry = Entry, Field = "Class" }, Class)
			end
			if not NameAndTypeEntry then
				AddIncomplete({ Entry = Entry, Field = "NameAndType" }, NameAndType)
			end
		elseif TagNumeric == CONSTANT_Methodref then
			const Class = Reader:ReadFixed("U16")
			const NameAndType = Reader:ReadFixed("U16")
			const ClassEntry = ConstantPool[Class]
			const NameAndTypeEntry = ConstantPool[NameAndType]
			local Entry = {
				Tag = "CONSTANT_Methodref",
				Class = ClassEntry,
				NameAndType = NameAndTypeEntry
			}
			ConstantPool[I] = Entry
			if not ClassEntry then
				AddIncomplete({ Entry = Entry, Field = "Class" }, Class)
			end
			if not NameAndTypeEntry then
				AddIncomplete({ Entry = Entry, Field = "NameAndType" }, NameAndType)
			end
		elseif TagNumeric == CONSTANT_InterfaceMethodref then
			const Class = Reader:ReadFixed("U16")
			const NameAndType = Reader:ReadFixed("U16")
			const ClassEntry = ConstantPool[Class]
			const NameAndTypeEntry = ConstantPool[NameAndType]
			local Entry = {
				Tag = "CONSTANT_InterfaceMethodref",
				Class = ClassEntry,
				NameAndType = NameAndTypeEntry
			}
			ConstantPool[I] = Entry
			if not ClassEntry then
				AddIncomplete({ Entry = Entry, Field = "Class" }, Class)
			end
			if not NameAndTypeEntry then
				AddIncomplete({ Entry = Entry, Field = "NameAndType" }, NameAndType)
			end
		elseif TagNumeric == CONSTANT_String then
			const String = Reader:ReadFixed("U16")
			const StringEntry = ConstantPool[String]
			local Entry = {
				Tag = "CONSTANT_String",
				String = StringEntry
			}
			ConstantPool[I] = Entry
			if not StringEntry then
				AddIncomplete({ Entry = Entry, Field = "String" }, String)
			end
		elseif TagNumeric == CONSTANT_Integer then
			const Entry: Types.ConstantPoolIntegerInfo = {
				Tag = "CONSTANT_Integer",
				Value = Reader:ReadFixed("I32")
			}
			ConstantPool[I] = Entry
		elseif TagNumeric == CONSTANT_Float then
			const Entry: Types.ConstantPoolFloatInfo = {
				Tag = "CONSTANT_Float",
				Value = Reader:ReadFixed("F32")
			}
			ConstantPool[I] = Entry
		elseif TagNumeric == CONSTANT_Long then
			const Entry: Types.ConstantPoolLongInfo = {
				Tag = "CONSTANT_Long",
				Low = Reader:ReadFixed("U32"),
				High = Reader:ReadFixed("U32")
			}
			ConstantPool[I] = Entry
			SkipNext = true
		elseif TagNumeric == CONSTANT_Double then
			const Entry: Types.ConstantPoolDoubleInfo = {
				Tag = "CONSTANT_Double",
				Value = Reader:ReadFixed("F64")
			}
			ConstantPool[I] = Entry
			SkipNext = true
		elseif TagNumeric == CONSTANT_NameAndType then
			const Name = Reader:ReadFixed("U16")
			const Descriptor = Reader:ReadFixed("U16")
			const NameEntry = ConstantPool[Name]
			const DescriptorEntry = ConstantPool[Descriptor]
			local Entry = {
				Tag = "CONSTANT_NameAndType",
				Name = NameEntry,
				Descriptor = DescriptorEntry
			}
			ConstantPool[I] = Entry
			if not NameEntry then
				AddIncomplete({ Entry = Entry, Field = "Name" }, Name)
			end
			if not DescriptorEntry then
				AddIncomplete({ Entry = Entry, Field = "Descriptor" }, Descriptor)
			end
		elseif TagNumeric == CONSTANT_Utf8 then
			const Length = Reader:ReadFixed("U16")
			for I = 0, Length - 1 do
				const Byte = buffer.readu8(Reader.Buffer, Reader.Offset + I)
				if Byte == 0x00 or (Byte >= 0xF0 and Byte <= 0xFF) then
					error("***")
				end
			end
			const Entry: Types.ConstantPoolUtf8Info = {
				Tag = "CONSTANT_Utf8",
				Value = Reader:ReadString(Length)
			}
			ConstantPool[I] = Entry
		elseif TagNumeric == CONSTANT_MethodHandle then
			const ReferenceKind = Reader:ReadFixed("U8")
			const ReferenceIndex = Reader:ReadFixed("U16")
			const ReferenceEntry = ConstantPool[ReferenceIndex]
			const Entry = {
				Tag = "CONSTANT_MethodHandle",
				Kind = ReferenceKind,
				Reference = ReferenceEntry
			}
			ConstantPool[I] = Entry
			if not ReferenceEntry then
				AddIncomplete({ Entry = Entry, Field = "Reference" }, ReferenceIndex)
			end
		elseif TagNumeric == CONSTANT_MethodType then
			const DescriptorIndex = Reader:ReadFixed("U16")
			const DescriptorEntry = ConstantPool[DescriptorIndex]
			local Entry = {
				Tag = "CONSTANT_MethodType",
				Descriptor = DescriptorEntry
			}
			ConstantPool[I] = Entry
			if not DescriptorEntry then
				AddIncomplete({ Entry = Entry, Field = "Descriptor" }, DescriptorIndex)
			end
		elseif TagNumeric == CONSTANT_Dynamic then
			error("!")
		elseif TagNumeric == CONSTANT_InvokeDynamic then
			const BootstrapMethodAttrIndex = Reader:ReadFixed("U16")
			const NameAndType = Reader:ReadFixed("U16")
			const NameAndTypeEntry = ConstantPool[NameAndType]
			local Entry = {
				Tag = "CONSTANT_InvokeDynamic",
				BootstrapMethodAttrIndex = BootstrapMethodAttrIndex,
				NameAndType = NameAndTypeEntry
			}
			ConstantPool[I] = Entry
			if not NameAndTypeEntry then
				AddIncomplete({ Entry = Entry, Field = "NameAndType" }, NameAndType)
			end
		elseif TagNumeric == CONSTANT_Module then
			error("!")
		elseif TagNumeric == CONSTANT_Package then
			error("!")
		end
		
		const IncompleteTables = ConstantPoolReferencing[I]
		if IncompleteTables then
			for _, Entry in IncompleteTables do
				Entry.Entry[Entry.Field] = ConstantPool[I]
			end
			ConstantPoolReferencing[I] = nil
		end
	end
	for _, Entry in ConstantPool do
		if Entry.Tag == "CONSTANT_Class" then
			const Entry = Entry :: Types.ConstantPoolClassInfo
			if Entry.Name.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
			if not VerifyBinaryName(Entry.Name.Value) then
				if string.sub(Entry.Name.Value, 1, 1) == '[' then
					if not VerifyFieldDescriptor(Entry.Name.Value) then
						error("***")
					end
				else
					error("***")
				end
			end
		elseif Entry.Tag == "CONSTANT_Fieldref" then
			const Entry = Entry :: Types.ConstantPoolFieldrefInfo
			if Entry.Class.Tag ~= "CONSTANT_Class" then
				warn("***")
			end
			if Entry.NameAndType.Tag ~= "CONSTANT_NameAndType" then
				error("***")
			end
			if not VerifyUnqualifiedName(Entry.NameAndType.Name.Value) then
				error("***")
			end
			if not VerifyFieldDescriptor(Entry.NameAndType.Descriptor.Value) then
				error("***")
			end
		elseif Entry.Tag == "CONSTANT_Methodref" then
			const Entry = Entry :: Types.ConstantPoolMethodrefInfo
			if Entry.Class.Tag ~= "CONSTANT_Class" then
				error("***")
			end
			if Entry.NameAndType.Tag ~= "CONSTANT_NameAndType" then
				error("***")
			end
			if string.sub(Entry.NameAndType.Name.Value, 1, 1) == "<" then
				if Entry.NameAndType.Name.Value ~= "<init>" then
					error("***")
				end
				if string.sub(Entry.NameAndType.Descriptor.Value, #Entry.NameAndType.Descriptor.Value - 1) ~= ")V" then
					error("***")
				end
			else
				if not VerifyMethodDescriptor(Entry.NameAndType.Descriptor.Value) then
					error("***")
				end
			end
		elseif Entry.Tag == "CONSTANT_InterfaceMethodref" then
			const Entry = Entry :: Types.ConstantPoolInterfaceMethodrefInfo
			if Entry.Class.Tag ~= "CONSTANT_Class" then
				error("***")
			end
			if Entry.NameAndType.Tag ~= "CONSTANT_NameAndType" then
				error("***")
			end
			if not VerifyMethodDescriptor(Entry.NameAndType.Descriptor.Value) then
				error("***")
			end
		elseif Entry.Tag == "CONSTANT_String" then
			const Entry = Entry :: Types.ConstantPoolStringInfo
			if Entry.String.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
		elseif Entry.Tag == "CONSTANT_NameAndType" then
			const Entry = Entry :: Types.ConstantPoolNameAndTypeInfo
			if Entry.Name.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
			if not VerifyUnqualifiedName(Entry.Name.Value) then
				error("***")
			end
			if Entry.Descriptor.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
			if not (VerifyFieldDescriptor(Entry.Descriptor.Value) or VerifyMethodDescriptor(Entry.Descriptor.Value)) then
				error("***")
			end
		elseif
			Entry.Tag == "CONSTANT_Utf8" or Entry.Tag == "CONSTANT_Integer" or
			Entry.Tag == "CONSTANT_Float" or Entry.Tag == "CONSTANT_Double" or
			Entry.Tag == "CONSTANT_Long"
		then
		elseif Entry.Tag == "CONSTANT_InvokeDynamic" then
			--warn(`TODO.....{Entry}`)
			const Entry = Entry :: Types.ConstantPoolInvokeDynamicInfo
			if Entry.NameAndType.Tag ~= "CONSTANT_NameAndType" then
				error("***")
			end
			if not VerifyMethodDescriptor(Entry.NameAndType.Descriptor.Value) then
				error("***")
			end
		elseif Entry.Tag == "CONSTANT_MethodHandle" then
			const Entry = Entry :: Types.ConstantPoolMethodHandleInfo
			if Entry.Kind == REF_invokeStatic or Entry.Kind == REF_invokeSpecial then
				if Major < 52 then
					if Entry.Reference.Tag ~= "CONSTANT_Methodref" then
						error("***")
					end
				else
					if Entry.Reference.Tag ~= "CONSTANT_InterfaceMethodref" and Entry.Reference.Tag ~= "CONSTANT_Methodref" then
						error("***")
					end
				end
			else
				error(`*** {Entry.Kind}`)
			end
		elseif Entry.Tag == "CONSTANT_MethodType" then
			const Entry = Entry :: Types.ConstantPoolMethodTypeInfo
			if Entry.Descriptor.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
			if not VerifyMethodDescriptor(Entry.Descriptor.Value) then
				error("***")
			end
		else
			error(`Needs verification: {Entry.Tag}`)
		end
	end
	const AccessFlags = Reader:ReadFixed("U16")
	const Flags: Types.Flags<Types.ClassFileAccessFlag> = {}
	for Mask, Flag in ClassFlagMapping do
		if not bit32.btest(AccessFlags, Mask) then
			continue
		end
		Flags[Flag] = Mask
	end

	if Flags["ACC_MODULE"] then
		if bit32.band(bit32.bnot(0x8000)) ~= 0 then
			error("***")
		end
		if Major < 53 then
			error("***")
		end
	else
		if Flags["ACC_INTERFACE"] then
			if not Flags["ACC_ABSTRACT"] then
				error("***")
			end
			if Flags["ACC_FINAL"] or Flags["ACC_SUPER"] or Flags["ACC_ENUM"] then
				error("***")
			end
		else
			if Flags["ACC_ANNOTATION"] then
				error("***")
			end
			if Flags["ACC_FINAL"] and Flags["ACC_ABSTRACT"] then
				error("***")
			end
		end
	end

	const ThisClassEntry = ConstantPool[Reader:ReadFixed("U16")]
	if not ThisClassEntry or ThisClassEntry.Tag ~= "CONSTANT_Class" then
		error("***")
	end
	const ThisClass = ThisClassEntry :: Types.ConstantPoolClassInfo
	local SuperClass: Types.ConstantPoolClassInfo? = nil
	const SuperClassIndex = Reader:ReadFixed("U16")
	if SuperClassIndex ~= 0 then
		const SuperClassEntry = ConstantPool[SuperClassIndex]
		if not SuperClassEntry or SuperClassEntry.Tag ~= "CONSTANT_Class" then
			print(SuperClassIndex, SuperClassEntry, ConstantPool)
			error("***")
		end
		SuperClass = SuperClassEntry :: Types.ConstantPoolClassInfo
	end
	const InterfacesCount = Reader:ReadFixed("U16")
	const Interfaces: { Types.ConstantPoolClassInfo } = {}
	for I = 1, InterfacesCount do
		const InterfaceEntry = ConstantPool[Reader:ReadFixed("U16")]
		if not InterfaceEntry or InterfaceEntry.Tag ~= "CONSTANT_Class" then
			error("***")
		end
		Interfaces[I] = InterfaceEntry :: Types.ConstantPoolClassInfo
	end

	const function ReadAttributes(
		Length: number,
		Location: "ClassFile" | "FieldInfo" | "MethodInfo" | "RecordComponentInfo" | "Code"
	): { Types.AttributeInfo }
		const Attributes: { Types.AttributeInfo } = {}
		const Counts: { [string]: number } = {}
		for I = 1, Length do
			const NameEntry = ConstantPool[Reader:ReadFixed("U16")]
			if not NameEntry or NameEntry.Tag ~= "CONSTANT_Utf8" then
				error("***")
			end
			const Name = NameEntry :: Types.ConstantPoolUtf8Info
			local Attribute: Types.AttributeInfo? = nil
			const Length = Reader:ReadFixed("U32")
			if Location == "ClassFile" then
				if Name.Value == "BootstrapMethods" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const BootstrapMethods: { Types.BootstrapMethodsAttributeBootstrapMethod } = {}
					for J = 0, Reader:ReadFixed("U16") - 1 do
						const BootstrapMethodRef = ConstantPool[Reader:ReadFixed("U16")]
						if not BootstrapMethodRef or BootstrapMethodRef.Tag ~= "CONSTANT_MethodHandle" then
							error("***")
						end
						const Arguments: { Types.ConstantPoolInfo } = {}
						for K = 1, Reader:ReadFixed("U16") do
							const Loadable = ConstantPool[Reader:ReadFixed("U16")]
							if
								Loadable.Tag ~= "CONSTANT_Integer" and
								Loadable.Tag ~= "CONSTANT_Float" and
								Loadable.Tag ~= "CONSTANT_Long" and
								Loadable.Tag ~= "CONSTANT_Double" and
								Loadable.Tag ~= "CONSTANT_Class" and
								Loadable.Tag ~= "CONSTANT_String" and
								Loadable.Tag ~= "CONSTANT_MethodHandle" and
								Loadable.Tag ~= "CONSTANT_MethodType" and
								Loadable.Tag ~= "CONSTANT_Dynamic"
							then
								error("***")
							end
							Arguments[K] = Loadable
						end
						BootstrapMethods[J] = {
							BootstrapMethodRef = BootstrapMethodRef :: Types.ConstantPoolMethodHandleInfo,
							BootstrapArguments = Arguments
						}
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						BootstrapMethods = BootstrapMethods
					}
				elseif Name.Value == "NestHost" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const HostClass = ConstantPool[Reader:ReadFixed("U16")]
					if not HostClass or HostClass.Tag ~= "CONSTANT_Class" then
						error("***")
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						HostClass = HostClass :: Types.ConstantPoolClassInfo
					}
				elseif Name.Value == "NestMembers" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const Classes: { Types.ConstantPoolClassInfo } = {}
					for J = 1, Reader:ReadFixed("U16") do
						const Class = ConstantPool[Reader:ReadFixed("U16")]
						if not Class or Class.Tag ~= "CONSTANT_Class" then
							error("***")
						end
						Classes[J] = Class :: Types.ConstantPoolClassInfo
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Classes = Classes
					}
				elseif Name.Value == "PermittedSubclasses" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const PermittedSubclasses: { Types.ConstantPoolClassInfo } = {}
					for J = 1, Reader:ReadFixed("U16") do
						const Class = ConstantPool[Reader:ReadFixed("U16")]
						if not Class or Class.Tag ~= "CONSTANT_Class" then
							error("***")
						end
						PermittedSubclasses[J] = Class :: Types.ConstantPoolClassInfo
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						PermittedSubclasses = PermittedSubclasses
					}
				elseif Name.Value == "InnerClasses" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const Classes: { Types.InnerClassesAttributeClass } = {}
					for J = 1, Reader:ReadFixed("U16") do
						const InnerClassIndex = Reader:ReadFixed("U16")
						const InnerClassInfo = ConstantPool[InnerClassIndex]
						if not InnerClassInfo or InnerClassInfo.Tag ~= "CONSTANT_Class" then
							error("***")
						end
						const OuterClassIndex = Reader:ReadFixed("U16")
						if OuterClassIndex == InnerClassIndex then
							error("***")
						end
						const OuterClassInfo = ConstantPool[OuterClassIndex]
						if OuterClassInfo then
							if OuterClassInfo.Tag ~= "CONSTANT_Class" then
								error("***")
							end
						elseif OuterClassIndex ~= 0 then
							error("***")
						end
						const InnerNameIndex = Reader:ReadFixed("U16")
						const InnerName = ConstantPool[InnerNameIndex]
						if InnerName then
							if InnerName.Tag ~= "CONSTANT_Utf8" then
								error("***")
							end
						elseif InnerNameIndex ~= 0 then
							error("***")
						end
						const InnerClassAccessFlags = Reader:ReadFixed("U16")

						const Flags: Types.Flags<Types.NestedClassAccessFlag> = {}
						for Mask, Flag in NestedClassFlagMapping do
							if not bit32.btest(InnerClassAccessFlags, Mask) then
								continue
							end
							Flags[Flag] = Mask
						end
						
						const NestedClass: Types.InnerClassesAttributeClass = {
							InnerClass = InnerClassInfo :: Types.ConstantPoolClassInfo,
							OuterClass = OuterClassInfo :: Types.ConstantPoolClassInfo?,
							InnerName = InnerName :: Types.ConstantPoolUtf8Info,
							InnerAccessFlags = Flags
						}
						Classes[J] = NestedClass
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Classes = Classes
					}
				elseif Name.Value == "EnclosingMethod" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const Class = ConstantPool[Reader:ReadFixed("U16")]
					if not Class or Class.Tag ~= "CONSTANT_Class" then
						error("***")
					end 
					const MethodIndex = Reader:ReadFixed("U16")
					const Method = ConstantPool[MethodIndex]
					if ((not Method) and MethodIndex ~= 0) or (Method and Method.Tag ~= "CONSTANT_NameAndType") then
						error("***")
					end 
					const NewAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Class = Class,
						Method = Method
					}
					Attribute = NewAttribute
				elseif Name.Value == "Synthetic" then
				elseif Name.Value == "Signature" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const Signature = ConstantPool[Reader:ReadFixed("U16")]
					if not Signature or Signature.Tag ~= "CONSTANT_Utf8" then
						error("***")
					end 
					const NewAttribute: Types.SignatureAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Signature = Signature :: Types.ConstantPoolUtf8Info
					}
					Attribute = NewAttribute
				elseif Name.Value == "Record" then
					error("?")
				elseif Name.Value == "SourceFile" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					if Length ~= 2 then
						error("***")
					end
					const SourceFile = ConstantPool[Reader:ReadFixed("U16")]
					if not SourceFile or SourceFile.Tag ~= "CONSTANT_Utf8" then
						error("***")
					end 
					const NewAttribute: Types.SourceFileAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						SourceFile = SourceFile :: Types.ConstantPoolUtf8Info
					}
					Attribute = NewAttribute
				end
			elseif Location == "FieldInfo" then
				if Name.Value == "ConstantValue" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					
					const ConstantValue = ConstantPool[Reader:ReadFixed("U16")]
					if not ConstantValue then
						error("***")
					end 
					const NewAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						ConstantValue = ConstantValue
					}
					Attribute = NewAttribute
				elseif Name.Value == "Synthetic" then
					if Length ~= 0 then
						error("***")
					end
				elseif Name.Value == "Signature" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const Signature = ConstantPool[Reader:ReadFixed("U16")]
					if not Signature or Signature.Tag ~= "CONSTANT_Utf8" then
						error("***")
					end 
					const NewAttribute: Types.SignatureAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Signature = Signature :: Types.ConstantPoolUtf8Info
					}
					Attribute = NewAttribute
				end
			elseif Location == "MethodInfo" then
				if Name.Value == "Code" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const OffsetBefore = Reader.Offset
					const MaxStack = Reader:ReadFixed("U16")
					const MaxLocals = Reader:ReadFixed("U16")
					const Code = Reader:ReadBuffer(Reader:ReadFixed("U32"))
					const ExceptionTable: { Types.CodeAttributeException } = {}
					for I = 1, Reader:ReadFixed("U16") do
						const StartPC = Reader:ReadFixed("U16")
						const EndPC = Reader:ReadFixed("U16")
						const HandlerPC = Reader:ReadFixed("U16")
						const CatchType = Reader:ReadFixed("U16")
						local CatchTypeEntry: Types.ConstantPoolClassInfo? = nil
						if CatchType ~= 0 then
							const Entry: Types.ConstantPoolInfo = ConstantPool[CatchType]
							if not Entry then
								error("***")
							end
							if Entry.Tag ~= "CONSTANT_Class" then
								error("***")
							end
							CatchTypeEntry = Entry :: Types.ConstantPoolClassInfo
						end
						ExceptionTable[I] = {
							StartPC = StartPC,
							EndPC = EndPC,
							HandlerPC = HandlerPC,
							CatchType = CatchTypeEntry
						}
					end
					const Attributes = ReadAttributes(Reader:ReadFixed("U16"), "Code")
					if Reader.Offset - OffsetBefore ~= Length then
						error("***")
					end
					const NewAttribute: Types.CodeAttributeNoVerify = {
						Name = Name,
						MaxStack = MaxStack,
						MaxLocals = MaxLocals,
						CodeBuffer = Code,
						ExceptionTable = ExceptionTable,
						Attributes = Attributes
					}
					Attribute = NewAttribute
				elseif Name.Value == "Exceptions" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const ExceptionClasses: { Types.ConstantPoolClassInfo } = {}
					for J = 1, Reader:ReadFixed("U16") do
						const Class = ConstantPool[Reader:ReadFixed("U16")]
						if not Class or Class.Tag ~= "CONSTANT_Class" then
							error("***")
						end
						ExceptionClasses[J] = Class :: Types.ConstantPoolClassInfo
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						ExceptionClasses = ExceptionClasses
					}
				elseif Name.Value == "Synthetic" then
					if Length ~= 0 then
						error("***")
					end
				elseif Name.Value == "Signature" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					if Length ~= 2 then
						error("***")
					end
					const Signature = ConstantPool[Reader:ReadFixed("U16")]
					if not Signature or Signature.Tag ~= "CONSTANT_Utf8" then
						error("***")
					end 
					const NewAttribute: Types.SignatureAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						Signature = Signature :: Types.ConstantPoolUtf8Info
					}
					Attribute = NewAttribute
				end
			elseif Location == "Code" then
				if Name.Value == "StackMapTable" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const StackMapTable: { Types.StackMapFrame } = {}
					const function ReadVerificationTypeInfo(): Types.VerificationTypeInfo
						const Tag = Reader:ReadFixed("U8")
						if Tag == ITEM_Top then
							return { Tag = "ITEM_Top" }
						elseif Tag == ITEM_Integer then
							return { Tag = "ITEM_Integer" }
						elseif Tag == ITEM_Float then
							return { Tag = "ITEM_Float" }
						elseif Tag == ITEM_Null then
							return { Tag = "ITEM_Null" }
						elseif Tag == ITEM_UninitializedThis then
							return { Tag = "ITEM_UninitializedThis" }
						elseif Tag == ITEM_Object then
							const CPoolIndex = Reader:ReadFixed("U16")
							const Info: Types.VerificationTypeInfoObjectVariableInfo = {
								Tag = "ITEM_Object",
								CPoolIndex = CPoolIndex
							}
							return Info
						elseif Tag == ITEM_Uninitialized then
							const Offset = Reader:ReadFixed("U16")
							const Info: Types.VerificationTypeInfoUninitializedVariableInfo = {
								Tag = "ITEM_Uninitialized",
								Offset = Offset
							}
							return Info
						elseif Tag == ITEM_Long then
							return { Tag = "ITEM_Long" }
						elseif Tag == ITEM_Double then
							return { Tag = "ITEM_Double" }
						else
							error("***")
						end
					end
					
					for I = 1, Reader:ReadFixed("U16") do
						const Type = Reader:ReadFixed("U8")
						local Frame: Types.StackMapFrame
						if Type >= 0 and Type <= 63 then
							Frame = { Type = "SAME" }
						elseif Type >= 64 and Type <= 127 then
							Frame ={
								Type = "SAME_LOCALS_1_STACK_ITEM",
								Stack = { ReadVerificationTypeInfo() }
							}
						elseif Type == 247 then
							const OffsetDelta = Reader:ReadFixed("U16")
							const Stack = { ReadVerificationTypeInfo() }
							Frame = {
								Type = "SAME_LOCALS_1_STACK_ITEM_EXTENDED",
								OffsetDelta = OffsetDelta,
								Stack = Stack
							}
						elseif Type >= 248 and Type <= 250 then
							Frame = {
								Type = "CHOP",
								OffsetDelta = Reader:ReadFixed("U16")
							}
						elseif Type == 251 then
							Frame = {
								Type = "SAME_FRAME_EXTENDED",
								OffsetDelta = Reader:ReadFixed("U16")
							}
						elseif Type >= 252 and Type <= 254 then
							const OffsetDelta = Reader:ReadFixed("U16")
							const Locals: { Types.VerificationTypeInfo } = {}
							for J = 1, Type - 251 do
								Locals[J] = ReadVerificationTypeInfo()
							end
							const AppendFrame: Types.StackMapFrameAppendFrame = {
								Type = "APPEND",
								OffsetDelta = OffsetDelta,
								Locals = Locals
							}
							Frame = AppendFrame
						elseif Type == 255 then
							const OffsetDelta = Reader:ReadFixed("U16")
							const Locals: { Types.VerificationTypeInfo } = {}
							for J = 1, Reader:ReadFixed("U16") do
								Locals[J] = ReadVerificationTypeInfo()
							end
							const Stack: { Types.VerificationTypeInfo } = {}
							for J = 1, Reader:ReadFixed("U16") do
								Stack[J] = ReadVerificationTypeInfo()
							end
							const FullFrame: Types.StackMapFrameFullFrame = {
								Type = "FULL_FRAME",
								OffsetDelta = OffsetDelta,
								Locals = Locals,
								Stack = Stack
							}
							Frame = FullFrame
						else
							error(tostring(Type))
						end
						StackMapTable[I] = Frame
					end
					const NewAttribute: Types.StackMapTableAttribute = {
						Name = Name,
						StackMapTable = StackMapTable
					}
					Attribute = NewAttribute
				elseif Name.Value == "LineNumberTable" then
					const LineNumberTable: { Types.LineNumberTableAttributeEntry } = {}
					const LineNumberTableLength = Reader:ReadFixed("U16")
					if Length ~= 2 + (LineNumberTableLength * 4) then
						error("***")
					end
					for I = 1, LineNumberTableLength do
						const StartPC = Reader:ReadFixed("U16")
						const LineNumber = Reader:ReadFixed("U16")
						LineNumberTable[I] = {
							StartPC = StartPC,
							LineNumber = LineNumber
						}
					end
					const NewAttribute: Types.LineNumberTableAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						LineNumberTable = LineNumberTable
					}
					Attribute = NewAttribute
				elseif Name.Value == "LocalVariableTable" then
					const LocalVariableTable: { Types.LocalVariableTableAttributeVaraiable } = {}
					const LocalVariableTableLength = Reader:ReadFixed("U16")
					if Length ~= 2 + (LocalVariableTableLength * 10) then
						error("***")
					end
					for I = 1, LocalVariableTableLength do
						const StartPC = Reader:ReadFixed("U16")
						const Length = Reader:ReadFixed("U16")
						const Name = ConstantPool[Reader:ReadFixed("U16")]
						if not Name or Name.Tag ~= "CONSTANT_Utf8" then
							error("***")
						end
						const Name = Name :: Types.ConstantPoolUtf8Info
						if not VerifyUnqualifiedName(Name.Value) then
							error("***")
						end
						const Descriptor = ConstantPool[Reader:ReadFixed("U16")]
						if not Descriptor or Descriptor.Tag ~= "CONSTANT_Utf8" then
							error("***")
						end
						const Descriptor = Descriptor :: Types.ConstantPoolUtf8Info
						if not VerifyFieldDescriptor(Descriptor.Value) then
							error("***")
						end
						const Index = Reader:ReadFixed("U16")
						LocalVariableTable[I] = {
							StartPC = StartPC,
							Length = Length,
							Name = Name,
							Descriptor = Descriptor,
							Index = Index
						}
					end
					const NewAttribute: Types.LocalVariableTableAttribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						LocalVariableTable = LocalVariableTable
					}
					Attribute = NewAttribute
				elseif Name.Value == "LocalVariableTypeTable" then
					if Counts[Name.Value] then
						error("***")
					end
					Counts[Name.Value] = 1
					const LocalVariableTypeTable: { Types.LocalVariableTypeTableAttributeLocalVariable } = {}
					for J = 1, Reader:ReadFixed("U16") do
						const StartPC = Reader:ReadFixed("U16")
						const Length = Reader:ReadFixed("U16")
						const Name = ConstantPool[Reader:ReadFixed("U16")] :: Types.ConstantPoolUtf8Info?
						if not Name or Name.Tag ~= "CONSTANT_Utf8" or (not VerifyUnqualifiedName(Name.Value)) then
							error("***")
						end
						const Signature = ConstantPool[Reader:ReadFixed("U16")] :: Types.ConstantPoolUtf8Info?
						if not Signature or Signature.Tag ~= "CONSTANT_Utf8" then
							-- TODO.. Signature type verification
							error("***")
						end
						const Index = Reader:ReadFixed("U16")
						const LocalVariableType: Types.LocalVariableTypeTableAttributeLocalVariable = {
							StartPC = StartPC,
							Length = Length,
							Name = Name,
							Signature = Signature,
							Index = Index
						}
						LocalVariableTypeTable[J] = LocalVariableType
					end
					Attribute = {
						Name = Name :: Types.ConstantPoolUtf8Info,
						LocalVariableTypeTable = LocalVariableTypeTable
					}
				end
			elseif Location == "RecordComponentInfo" then
				if Name.Value == "Signature" then
					error("?")
				end
			end
			if not Attribute then
				Reader:Skip(Length)
				Attributes[I] = { Name = Name }
			else
				Attributes[I] = Attribute
			end
		end
		return Attributes
	end
	
	const FieldsCount = Reader:ReadFixed("U16")
	const Fields: { Types.FieldInfo } = {}

	for I = 1, FieldsCount do
		const AccessFlags = Reader:ReadFixed("U16")
		const FieldFlags: Types.Flags<Types.FieldInfoAccessFlag> = {}
		for Mask, Flag in FieldFlagMapping do
			if not bit32.btest(AccessFlags, Mask) then
				continue
			end
			FieldFlags[Flag] = Mask
		end
		local CheckAccessFlags = 0
		if FieldFlags["ACC_PUBLIC"] then CheckAccessFlags += 1 end
		if FieldFlags["ACC_PRIVATE"] then CheckAccessFlags += 1 end
		if FieldFlags["ACC_PROTECTED"] then CheckAccessFlags += 1 end
		if CheckAccessFlags > 1 then
			error("***")
		end
		if FieldFlags["ACC_FINAL"] and FieldFlags["ACC_VOLATILE"] then
			error("***")
		end
		if Flags["ACC_INTERFACE"] then
			if not (FieldFlags["ACC_PUBLIC"] and FieldFlags["ACC_STATIC"] and FieldFlags["ACC_FINAL"]) then
				error("***")
			end
			if FieldFlags["ACC_ENUM"] or FieldFlags["ACC_VOLATILE"] then
				error("***")
			end
		end
		const NameEntry = ConstantPool[Reader:ReadFixed("U16")]
		if not NameEntry or NameEntry.Tag ~= "CONSTANT_Utf8" then
			error("***")
		end
		const Name = NameEntry :: Types.ConstantPoolUtf8Info
		if not VerifyUnqualifiedName(Name.Value) then
			error("***")
		end
		const DescriptorEntry = ConstantPool[Reader:ReadFixed("U16")]
		if not DescriptorEntry or DescriptorEntry.Tag ~= "CONSTANT_Utf8" then
			error("***")
		end
		const Descriptor = DescriptorEntry :: Types.ConstantPoolUtf8Info
		if not VerifyFieldDescriptor(Descriptor.Value) then
			error("***")
		end
		const Attributes = ReadAttributes(Reader:ReadFixed("U16"), "FieldInfo")
		Fields[I] = {
			AccessFlags = FieldFlags,
			Name = Name,
			Descriptor = Descriptor,
			Attributes = Attributes
		}
	end
	
	const MethodsCount = Reader:ReadFixed("U16")
	const Methods: { Types.MethodInfo } = {}

	for I = 1, MethodsCount do
		const AccessFlags = Reader:ReadFixed("U16")
		const MethodFlags: Types.Flags<Types.MethodInfoAccessFlag> = {}
		for Mask, Flag in MethodFlagMapping do
			if not bit32.btest(AccessFlags, Mask) then
				continue
			end
			MethodFlags[Flag] = Mask
		end
		const NameEntry = ConstantPool[Reader:ReadFixed("U16")]
		if not NameEntry or NameEntry.Tag ~= "CONSTANT_Utf8" then
			error("***")
		end
		const Name = NameEntry :: Types.ConstantPoolUtf8Info
		if Name.Value == "<clinit>" then
			if Major >= 51 and (not MethodFlags["ACC_STATIC"]) then
				error("***")
			end
		else
			local CheckAccessFlags = 0
			if MethodFlags["ACC_PUBLIC"] then CheckAccessFlags += 1 end
			if MethodFlags["ACC_PRIVATE"] then CheckAccessFlags += 1 end
			if MethodFlags["ACC_PROTECTED"] then CheckAccessFlags += 1 end
			if CheckAccessFlags > 1 then
				error("***")
			end
			if Flags["ACC_INTERFACE"] then
				if MethodFlags["ACC_PROTECTED"] or MethodFlags["ACC_FINAL"] or MethodFlags["ACC_SYNCHRONIZED"] or MethodFlags["ACC_NATIVE"] then
					error("***")
				end
				if Major < 52 then
					if not (MethodFlags["ACC_PUBLIC"] and MethodFlags["ACC_ABSTRACT"]) then
						error("***")
					end
				else
					if not (MethodFlags["ACC_PUBLIC"] or MethodFlags["ACC_PRIVATE"]) then
						error("***")
					end
				end
			end
			if MethodFlags["ACC_ABSTRACT"] then
				if
					MethodFlags["ACC_PRIVATE"] or
					MethodFlags["ACC_STATIC"] or
					MethodFlags["ACC_FINAL"] or
					MethodFlags["ACC_SYNCHRONIZED"] or
					MethodFlags["ACC_NATIVE"] or
					(Major >= 46 and Major <= 60 and MethodFlags["ACC_STRICT"])
				then
					error("***")
				end
			end
			if
				Name.Value == "<init>" and
				(
					MethodFlags["ACC_STATIC"] or
						MethodFlags["ACC_FINAL"] or
						MethodFlags["ACC_SYNCHRONIZED"] or
						MethodFlags["ACC_BRIDGE"] or
						MethodFlags["ACC_NATIVE"] or
						MethodFlags["ACC_ABSTRACT"] or
						MethodFlags["ACC_STRICT"]
				)
			then
				error("***")
			end
		end
		if Name.Value == "<init>" or Name.Value == "<clinit>" then
			if Flags["ACC_INTERFACE"] then
				error("***")
			end
		elseif not VerifyUnqualifiedNameMethod(Name.Value) then
			error("***")
		end
		const DescriptorEntry = ConstantPool[Reader:ReadFixed("U16")]
		if not DescriptorEntry or DescriptorEntry.Tag ~= "CONSTANT_Utf8" then
			error("***")
		end
		const Descriptor = DescriptorEntry :: Types.ConstantPoolUtf8Info
		if not VerifyMethodDescriptor(Descriptor.Value) then
			error("***")
		end
		if Name.Value == "<init>" and string.sub(Descriptor.Value, #Descriptor - 2) ~= ")V" then
			error("***")
		end
		if Name.Value == "<clinit>" then
			if Major >= 51 and Descriptor.Value ~= "()V" then
				error("***")
			elseif string.sub(Descriptor.Value, #Descriptor - 2) ~= ")V" then
				error("***")
			end
		end
		const Attributes = ReadAttributes(Reader:ReadFixed("U16"), "MethodInfo")
		local CodeAttribute = false
		for _, Attribute in Attributes do
			if Attribute.Name.Value == "Code" then
				CodeAttribute = true
				break
			end
		end
		if MethodFlags["ACC_NATIVE"] or MethodFlags["ACC_ABSTRACT"] then
			if CodeAttribute then
				error("***")
			end
		elseif not CodeAttribute then
			error("***")
		end
		Methods[I] = {
			AccessFlags = MethodFlags,
			Name = NameEntry :: Types.ConstantPoolUtf8Info,
			Descriptor = DescriptorEntry :: Types.ConstantPoolUtf8Info,
			Attributes = Attributes
		}
	end
	
	const Attributes = ReadAttributes(Reader:ReadFixed("U16"), "ClassFile")
	if Flags["ACC_MODULE"] then
		if ThisClass.Name.Value ~= "module-info" then
			error("***")
		end
		if SuperClass or #Interfaces > 0 or #Fields > 0 or #Methods > 0 then
			error("***")
		end
		local ModulePresent = false
		for _, Attribute in Attributes do
			if Attribute.Name.Value == "Module" then
				ModulePresent = true
			elseif ModuleDisallowed[Attribute.Name.Value] then
				error("***")
			end
		end
		if not ModulePresent then
			error("***")
		end
	end
	
	if Reader.Offset ~= buffer.len(Reader.Buffer) then
		error("***")
	end
	
	for _, Method in Methods do
		for I, Attribute in Method.Attributes do
			if Attribute.Name.Value == "Code" then
				const Attribute = Attribute :: Types.CodeAttributeNoVerify
				const VerifiedCode = VerifyJavaVirtualMachineCode(
					Major,
					Attribute.CodeBuffer,
					Attribute.MaxLocals,
					ConstantPool,
					Reader.Endian,
					Attributes
				)
				const Attribute = (Attribute :: Types.AttributeInfo) :: Types.CodeAttribute
				Attribute.Code = VerifiedCode
				Method.Attributes[I] = Attribute
			end
		end
	end
	
	const ClassFile: Types.ClassFile = {
		SubjectKind = "ClassFile",
		Version = bit32.bor(bit32.lshift(Major, 16), Minor),
		ConstantPool = ConstantPool,
		AccessFlags = Flags,
		ThisClass = ThisClass,
		SuperClass = SuperClass,
		Interfaces = Interfaces,
		Fields = Fields,
		Methods = Methods,
		Attributes = Attributes
	}
	return ClassFile
end

return Decode