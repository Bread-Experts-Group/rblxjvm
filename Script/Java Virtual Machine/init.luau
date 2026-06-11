--!strict
--!native
--!optimize 2
const ClassDecoder = require(script.Parent["Class Binary Decoder"])
const BufferCommon = require(script.Parent["Buffer Common"])
const BufferReader = require(script.Parent["Buffer Reader"])
const BufferWriter = require(script.Parent["Buffer Writer"])
const JVMDebug = require(script.Parent["JVM Debug"])

const BytecodeTypes = require(script.Parent["Bytecode Types"])
const CommonTypes = require(script.Parent["Common Types"])
const JVMTypes = require(script.Parent["JVM Types"])
const Types = require(script.Parent.Types)

const T_BOOLEAN = 4
const T_CHAR = 5
const T_FLOAT = 6
const T_DOUBLE = 7
const T_BYTE = 8
const T_SHORT = 9
const T_INT = 10
const T_LONG = 11

const NULL: JVMTypes.JavaVirtualMachineObject = {} :: any

const JDWP_EventKind_SINGLE_STEP = 1
const JDWP_EventKind_BREAKPOINT = 2
const JDWP_EventKind_FRAME_POP = 3
const JDWP_EventKind_EXCEPTION = 4
const JDWP_EventKind_USER_DEFINED = 5
const JDWP_EventKind_THREAD_START = 6
const JDWP_EventKind_THREAD_DEATH = 7
const JDWP_EventKind_CLASS_PREPARE = 8
const JDWP_EventKind_CLASS_UNLOAD = 9
const JDWP_EventKind_CLASS_LOAD = 10
const JDWP_EventKind_FIELD_ACCESS = 20
const JDWP_EventKind_FIELD_MODIFICATION = 21
const JDWP_EventKind_EXCEPTION_CATCH = 30
const JDWP_EventKind_METHOD_ENTRY = 40
const JDWP_EventKind_METHOD_EXIT = 41
const JDWP_EventKind_METHOD_EXIT_WITH_RETURN_VALUE = 42
const JDWP_EventKind_MONITOR_CONTENDED_ENTER = 43
const JDWP_EventKind_MONITOR_CONTENDED_ENTERED = 44
const JDWP_EventKind_MONITOR_WAIT = 45
const JDWP_EventKind_MONITOR_WAITED = 46
const JDWP_EventKind_VM_START = 90
const JDWP_EventKind_VM_DEATH = 99

const JDWP_Error_NONE = 0
const JDWP_Error_INVALID_THREAD = 10
const JDWP_Error_INVALID_THREAD_GROUP = 11
const JDWP_Error_INVALID_OBJECT = 20
const JDWP_Error_INVALID_CLASS = 21
const JDWP_Error_INVALID_METHODID = 23
const JDWP_Error_INVALID_FIELDID = 25
const JDWP_Error_INVALID_FRAMEID = 30
const JDWP_Error_INVALID_SLOT = 35
const JDWP_Error_NOT_IMPLEMENTED = 99
const JDWP_Error_ABSENT_INFORMATION = 101
const JDWP_Error_INVALID_EVENT_TYPE = 102
const JDWP_Error_INTERNAL = 113
const JDWP_Error_INVALID_STRING = 506
const JDWP_Error_INVALID_ARRAY = 508

const JDWP_Tag_ARRAY = 91
const JDWP_Tag_BYTE = 66
const JDWP_Tag_CHAR = 67
const JDWP_Tag_OBJECT = 76
const JDWP_Tag_FLOAT = 70
const JDWP_Tag_DOUBLE = 68
const JDWP_Tag_INT = 73
const JDWP_Tag_LONG = 74
const JDWP_Tag_SHORT = 83
const JDWP_Tag_VOID = 86
const JDWP_Tag_BOOLEAN = 90
const JDWP_Tag_STRING = 115
const JDWP_Tag_THREAD = 116
const JDWP_Tag_THREAD_GROUP = 103
const JDWP_Tag_CLASS_LOADER = 108
const JDWP_Tag_CLASS_OBJECT = 99

const JDWP_InvokeOptions_INVOKE_SINGLE_THREADED = 0x01

const function JDWPTypeTag(Class: JVMTypes.JavaVirtualMachineClass): number
	if Class.Type == "ARRAY" then
		return 3
	elseif Class.File.AccessFlags.ACC_INTERFACE then
		return 2
	end
	return 1
end

const function JDWPSignature(Class: JVMTypes.JavaVirtualMachineClass): string
	local Signature = ""
	local LookingAt = Class
	while LookingAt.Type == "ARRAY" do
		Signature ..= '['
		LookingAt = (LookingAt :: JVMTypes.JavaVirtualMachineArrayClass).ComponentClass
	end
	Signature ..= `L{Class.File.ThisClass.Name.Value};`
	return Signature
end

const function JDWPStatus(Class: JVMTypes.JavaVirtualMachineClass): number
	return if Class.Status == "DERIVATION" then 1
		elseif Class.Status == "PREPARED" then 2
		elseif Class.Status == "INITIALIZED" then 4
		else 8
end

const function CreateReclaimable<T>(): JVMTypes.ReclaimableIndexedTable<T>
	const NewTable = {
		Indices = {},
		Values = {}
	}
	const WeakMT = { __mode = "kv" }
	setmetatable(NewTable.Indices, WeakMT)
	setmetatable(NewTable.Values, WeakMT)
	return NewTable
end

const function InsertIntoReclaimable<T>(Reclaimable: JVMTypes.ReclaimableIndexedTable<T>, Value: T): number
	const ID = Reclaimable.Values[Value]
	if ID then
		return ID
	end
	while true do
		const Candidate = math.random(-2^31+1, 2^31-1)
		if Reclaimable.Indices[Candidate] or Candidate == 0 then
			continue
		end
		Reclaimable.Indices[Candidate] = Value
		Reclaimable.Values[Value] = Candidate
		return Candidate
	end
end

const function DescriptorToClasses(Thread: JVMTypes.JavaVirtualMachineThread?, Class: JVMTypes.JavaVirtualMachineClass, Descriptor: string): ({ JVMTypes.JavaVirtualMachineClass }?, JVMTypes.JavaVirtualMachineObject?)
	const Arguments: { string } = {}
	local Offset = 1
	local Prepend = ""
	while Offset <= #Descriptor do
		const First = string.sub(Descriptor, Offset, Offset)
		if First == "L" then
			const NewOffset = string.find(Descriptor, ";", Offset) :: number
			table.insert(Arguments, Prepend .. string.sub(Descriptor, Offset, NewOffset))
			Prepend = ""
			Offset = NewOffset + 1
		elseif First == "[" then
			local LocalOffset = 0
			while string.sub(Descriptor, Offset + LocalOffset, Offset + LocalOffset) == "[" do
				LocalOffset += 1
			end
			Prepend = string.sub(Descriptor, Offset, Offset + LocalOffset - 1)
			Offset += LocalOffset
		elseif First == '(' or First == ')' then
			Offset += 1
		else
			table.insert(Arguments, Prepend .. string.sub(Descriptor, Offset, Offset))
			Prepend = ""
			Offset += 1
		end
	end
	const ArgumentsClasses = {}
	for I, Argument in Arguments do
		if Argument == "Z" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveBOOLEAN
		elseif Argument == "B" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveBYTE
		elseif Argument == "C" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveCHAR
		elseif Argument == "S" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveSHORT
		elseif Argument == "I" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveINT
		elseif Argument == "F" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveFLOAT
		elseif Argument == "J" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveLONG
		elseif Argument == "D" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveDOUBLE
		elseif Argument == "V" then
			ArgumentsClasses[I] = Class.JavaVirtualMachine.PrimitiveVOID
		elseif string.sub(Argument, 1, 1) == 'L' then
			const Loaded, Throwable = Class.JavaVirtualMachine:GetClass(Thread, string.sub(Argument, 2, #Argument - 1), Class.DefiningLoader)
			if Throwable then
				return nil, Throwable
			end
			assert(Loaded)
			ArgumentsClasses[I] = Loaded
		else
			const Loaded, Throwable = Class.JavaVirtualMachine:GetClass(Thread, Argument, Class.DefiningLoader)
			if Throwable then
				return nil, Throwable
			end
			assert(Loaded)
			ArgumentsClasses[I] = Loaded
		end
	end
	return ArgumentsClasses, nil
end

const function ObjectGetField(
	self: JVMTypes.JavaVirtualMachineObject,
	Name: string,
	Descriptor: string
): JVMTypes.JavaVirtualMachineObjectField
	local LookingIn = self
	while LookingIn do
		const Field = LookingIn.Fields[Name]
		if Field and Field.File.Descriptor.Value == Descriptor then
			--FieldAccessControl(Field, self.Class)
			--warn("OBJECT ACCESS CONTROLS & INTERFACE")
			return Field
		end
		LookingIn = LookingIn.Super
	end
	error("***") -- NoSuchFieldError
end

const function CreateArrayClass(Thread: JVMTypes.JavaVirtualMachineThread, Component: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineArrayClass
	const File: Types.ClassFile = {
		SubjectKind = "ClassFile",
		Version = 0,
		ConstantPool = {},
		AccessFlags = { ACC_PUBLIC = 0x0001, ACC_ABSTRACT = 0x0400, ACC_FINAL = 0x0010 },
		ThisClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = "ARRAY_CLASS" } },
		SuperClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = "java/lang/Object" } } :: Types.ConstantPoolClassInfo,
		Interfaces = {},
		Fields = {},
		Methods = {},
		Attributes = {}
	}
	const Class = Component.JavaVirtualMachine:SkeletonClass(File)
	Class.Super = Component.JavaVirtualMachine:GetClass(nil, "java.lang.Object")
	const function EmbeddedClone(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
		const Array = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineArrayObject
		if Array == Array.Class.JavaVirtualMachine.PrimitiveBOOLEAN then
			error("bool")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveBYTE then
			error("bye")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveCHAR then
			error("char")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveSHORT then
			error("shortl")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveINT then
			error("int")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveLONG then
			error("long")
		elseif Array == Array.Class.JavaVirtualMachine.PrimitiveDOUBLE then
			error("doub;e")
		else
			const NewArray = Array.Class.ComponentClass:CreateArray(Thread, Array.ElementCapacity) :: JVMTypes.JavaVirtualMachineArrayObjectTable
			NewArray.Data = table.clone((Array :: JVMTypes.JavaVirtualMachineArrayObjectTable).Data)
			Frame.Return = NewArray
		end
	end
	table.insert(
		Class.Methods,
		{
			File = {
				AccessFlags = { ACC_NATIVE = 0x0100, ACC_PUBLIC = 0x0001 },
				Name = { Tag = "CONSTANT_Utf8" :: "CONSTANT_Utf8", Value = "clone" },
				Descriptor = { Tag = "CONSTANT_Utf8" :: "CONSTANT_Utf8", Value = "()Ljava/lang/Object;" },
				Attributes = {}
			},
			Class = Class,
			Arguments = {},
			Return = Component.JavaVirtualMachine.PrimitiveVOID,
			SignaturePolymorphic = false,
			Execute = EmbeddedClone
		}
	)
	const ArrayClass = Class :: JVMTypes.JavaVirtualMachineArrayClass
	ArrayClass.ComponentClass = Component
	ArrayClass.Type = "ARRAY"
	return ArrayClass
end

const function ClassCreateArray(
	Component: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Count: number
): JVMTypes.JavaVirtualMachineArrayObject
	const PreArray: JVMTypes.JavaVirtualMachineObject = CreateArrayClass(Thread, Component):NewObjectUninitialized()
	const Array: JVMTypes.JavaVirtualMachineArrayObject = PreArray :: JVMTypes.JavaVirtualMachineArrayObject
	Array.ElementCapacity = Count
	
	if Component == Component.JavaVirtualMachine.PrimitiveBOOLEAN then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create((Count / 8) + (if Count % 8 > 0 then 1 else 0))
	elseif Component == Component.JavaVirtualMachine.PrimitiveBYTE then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(Count)
	elseif Component == Component.JavaVirtualMachine.PrimitiveCHAR then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(2 * Count)
	elseif Component == Component.JavaVirtualMachine.PrimitiveSHORT then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(2 * Count)
	elseif Component == Component.JavaVirtualMachine.PrimitiveINT then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(4 * Count)
	elseif Component == Component.JavaVirtualMachine.PrimitiveLONG then
		error("long")
		--(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(8 * Count)
	elseif Component == Component.JavaVirtualMachine.PrimitiveDOUBLE then
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data = buffer.create(8 * Count)
	else
		const Nulls = {}
		for I = 0, Count - 1 do
			Nulls[I] = NULL
		end
		(Array :: JVMTypes.JavaVirtualMachineArrayObjectTable).Data = Nulls
	end

	const ObjectClass, Throwable = Thread.JavaVirtualMachine:GetClass(Thread, "java.lang.Object")
	if Throwable then
		error("!")
	end
	assert(ObjectClass)

	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			ObjectClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = Array }
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		error("***")
	end
	return Array
end

const function DecodeCharBuffer(Buffer: buffer): string
	local Decoded = ""
	local Offset = 0
	while Offset < buffer.len(Buffer) do
		Decoded = Decoded .. utf8.char(buffer.readu16(Buffer, Offset))
		Offset += 2
	end
	return Decoded
end

const function EncodeStringAsCharArray(Thread: JVMTypes.JavaVirtualMachineThread, String: string): JVMTypes.JavaVirtualMachineArrayObject
	const Array = Thread.JavaVirtualMachine.PrimitiveCHAR:CreateArray(Thread, #String) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
	for I, UTF16 in utf8.codes(String) do
		buffer.writeu16(Array.Data, (I - 1) * 2, UTF16)
	end
	return Array
end

const function ClassFileNameToBinaryName(Name: string): string
	const Replaced, _ = string.gsub(Name, "/", ".")
	return Replaced
end

const function PackageName(Name: string): string
	local Offset: number = 1
	repeat 
		const NextSeparator = string.find(Name, "%.", Offset + 1)
		if NextSeparator then
			Offset = NextSeparator
		end
	until not NextSeparator
	return string.sub(Name, 1, Offset - 1)
end

const function ClassAccessControl(
	Thread: JVMTypes.JavaVirtualMachineThread,
	Accessible: JVMTypes.JavaVirtualMachineClass,
	From: JVMTypes.JavaVirtualMachineClass
): JVMTypes.JavaVirtualMachineObject?
	--warn("COMPLIANCE: MODULES")
	if Accessible.File.AccessFlags["ACC_PUBLIC"] then
		return nil
	end
	const AccessiblePackage = PackageName(ClassFileNameToBinaryName(Accessible.File.ThisClass.Name.Value))
	const FromPackage = PackageName(ClassFileNameToBinaryName(From.File.ThisClass.Name.Value))
	if (not Accessible.File.AccessFlags["ACC_PUBLIC"]) and AccessiblePackage == FromPackage then
		return nil
	end
	
	const IllegalAccessErrorClass, Throwable = Accessible.JavaVirtualMachine:GetClass(Thread, "java.lang.IllegalAccessError", Accessible.DefiningLoader)
	if Throwable then
		return Throwable
	end
	if not IllegalAccessErrorClass then
		error("Impossible branch")
	end
	const IllegalAccessError = IllegalAccessErrorClass:NewObjectUninitialized()
	const String, Throwable = Accessible.JavaVirtualMachine:CreateString(
		Thread,
		ClassFileNameToBinaryName(Accessible.File.ThisClass.Name.Value) ..
			" is not accessible to " ..
			ClassFileNameToBinaryName(From.File.ThisClass.Name.Value)
	)
	if Throwable then
		return Throwable
	end
	if not String then
		error("Impossible branch")
	end
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			IllegalAccessErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
			{
				[0] = IllegalAccessError,
				[1] = String
			}
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return Exec.Exception
	end
	return IllegalAccessError
end

const function Subclass(
	Class: JVMTypes.JavaVirtualMachineClass,
	Of: JVMTypes.JavaVirtualMachineClass
): boolean
	if Class.File.ThisClass.Name.Value == Of.File.ThisClass.Name.Value then
		return false
	end
	
	local Check: JVMTypes.JavaVirtualMachineClass? = Class
	while Check do
		if Check.File.ThisClass.Name.Value == Of.File.ThisClass.Name.Value then
			return true
		end
		Check = Check.Super
	end
	return false
end

const function MethodAccessControl(
	Thread: JVMTypes.JavaVirtualMachineThread,
	Accessible: JVMTypes.JavaVirtualMachineMethod,
	SymbolicClass: JVMTypes.JavaVirtualMachineClass,
	From: JVMTypes.JavaVirtualMachineClass
): JVMTypes.JavaVirtualMachineObject?
	if Accessible.File.AccessFlags["ACC_PUBLIC"] then
		return nil
	end
	if Accessible.File.AccessFlags["ACC_PROTECTED"] and Subclass(From, Accessible.Class) then
		if Accessible.File.AccessFlags["ACC_STATIC"] then
			return nil
		elseif Subclass(SymbolicClass, From) or Subclass(From, SymbolicClass) then
			return nil
		end
	end
	if not Accessible.File.AccessFlags["ACC_PRIVATE"] then
		const AccessiblePackage = PackageName(ClassFileNameToBinaryName(Accessible.Class.File.ThisClass.Name.Value))
		const FromPackage = PackageName(ClassFileNameToBinaryName(From.File.ThisClass.Name.Value))
		if AccessiblePackage == FromPackage then
			return nil
		end
	else
		if Accessible.Class == From then
			return nil
		else
			local AccessibleNestHostAttribute = nil
			for _, Attribute in Accessible.File.Attributes do
				if Attribute.Name.Value == "NestHost" then
					AccessibleNestHostAttribute = Attribute
				end
			end
			local AccessibleNestHost
			if not AccessibleNestHostAttribute then
				AccessibleNestHost = Accessible
			else
				error("NEST CHECK. See 5.4.4")
			end
			local FromNestHostAttribute = nil
			for _, Attribute in From.File.Attributes do
				if Attribute.Name.Value == "NestHost" then
					FromNestHostAttribute = Attribute
				end
			end
			local FromNestHost
			if not FromNestHostAttribute then
				FromNestHost = From
			else
				error("NEST CHECK. See 5.4.4")
			end
			if AccessibleNestHost == FromNestHost then
				return nil
			end
		end
	end
	
	const IllegalAccessErrorClass, Throwable = Accessible.Class.JavaVirtualMachine:GetClass(Thread, "java.lang.IllegalAccessError", Accessible.Class.DefiningLoader)
	if Throwable then
		return Throwable
	end
	if not IllegalAccessErrorClass then
		error("Impossible branch")
	end
	const IllegalAccessError = IllegalAccessErrorClass:NewObjectUninitialized()
	const String, Throwable = Accessible.Class.JavaVirtualMachine:CreateString(
		Thread,
		ClassFileNameToBinaryName(Accessible.Class.File.ThisClass.Name.Value) ..
			'.' .. Accessible.File.Name.Value .. Accessible.File.Descriptor.Value ..
			" is not accessible to " ..
			ClassFileNameToBinaryName(From.File.ThisClass.Name.Value)
	)
	if Throwable then
		return Throwable
	end
	if not String then
		error("Impossible branch")
	end
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			IllegalAccessErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
			{
				[0] = IllegalAccessError,
				[1] = String
			}
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return Exec.Exception
	end
	return IllegalAccessError
end

const function FieldAccessControl(
	Accessible: JVMTypes.JavaVirtualMachineField,
	SymbolicClass: JVMTypes.JavaVirtualMachineClass,
	From: JVMTypes.JavaVirtualMachineClass
)
	if Accessible.File.AccessFlags["ACC_PUBLIC"] then
		return
	end
	if Accessible.File.AccessFlags["ACC_PROTECTED"] and Subclass(From, Accessible.Class) then
		if Accessible.File.AccessFlags["ACC_STATIC"] then
			return
		elseif Subclass(SymbolicClass, From) or Subclass(From, SymbolicClass) then
			return
		end
	end
	if not Accessible.File.AccessFlags["ACC_PRIVATE"] then
		const AccessiblePackage = PackageName(ClassFileNameToBinaryName(Accessible.Class.File.ThisClass.Name.Value))
		const FromPackage = PackageName(ClassFileNameToBinaryName(From.File.ThisClass.Name.Value))
		if AccessiblePackage == FromPackage then
			return
		end
	else
		if Accessible.Class.File.ThisClass.Name.Value == From.File.ThisClass.Name.Value then
			return
		end
		error("NEST CHECK. See 5.4.4")
	end
	error("***") -- IllegalAccessError
end

const function MethodOverrides(
	MethodOverriding: Types.MethodInfo,
	MethodOverridingClass: Types.ClassFile,
	MethodOverridden: Types.MethodInfo,
	MethodOverriddenClass: Types.ClassFile
): boolean
	if MethodOverridden.Name.Value ~= MethodOverriding.Name.Value then
		return false
	end
	if MethodOverridden.Descriptor.Value ~= MethodOverriding.Descriptor.Value then
		return false
	end
	if MethodOverriding.AccessFlags["ACC_PRIVATE"] or MethodOverridden.AccessFlags["ACC_PRIVATE"] then
		return false
	end
	if MethodOverridden.AccessFlags["ACC_PUBLIC"] or MethodOverridden.AccessFlags["ACC_PROTECTED"] then
		return true
	end
	const OverridingPackage = PackageName(ClassFileNameToBinaryName(MethodOverridingClass.ThisClass.Name.Value))
	const OverriddenPackage = PackageName(ClassFileNameToBinaryName(MethodOverriddenClass.ThisClass.Name.Value))
	if OverridingPackage == OverriddenPackage then
		return true
	end
	error("(b) if mA is declared in a class A and mC is declared in a class C, then there exists a method mB declared in a class B such that C is a subclass of B and B is a subclass of A and mC can override mB and mB can override mA.")
end

const function MethodOverrides2(
	MethodOverriding: JVMTypes.JavaVirtualMachineMethod,
	MethodOverridden: JVMTypes.JavaVirtualMachineMethod
): boolean
	return MethodOverrides(
		MethodOverriding.File, MethodOverriding.Class.File,
		MethodOverridden.File, MethodOverridden.Class.File
	)
end

const function ThreadCreateFrame(
	self: JVMTypes.JavaVirtualMachineThread,
	Method: JVMTypes.JavaVirtualMachineMethod,
	Parameters: { JVMTypes.MethodTypes }
): JVMTypes.JavaVirtualMachineThreadFrame
	if Method.File.AccessFlags["ACC_NATIVE"] then
		const Frame: JVMTypes.JavaVirtualMachineThreadFrame = {
			Kind = "NATIVE",
			Thread = self,
			Method = Method,
			LocalVariables = Parameters,
			Status = "NOT STARTED"
		}
		return Frame
	else
		local CodeAttribute: Types.CodeAttribute
		for _, Attribute in Method.File.Attributes do
			if Attribute.Name.Value == "Code" then
				CodeAttribute = Attribute :: Types.CodeAttribute
			end
		end

		const IndexToBCI, BCIToIndex = {}, {}
		for BCI, _ in CodeAttribute.Code do
			table.insert(IndexToBCI, BCI)
		end
		table.sort(IndexToBCI)
		for Index, BCI in IndexToBCI do
			BCIToIndex[BCI] = Index
		end

		const Frame: JVMTypes.JavaVirtualMachineThreadFrameJVM = {
			Kind = "JVM",
			Thread = self,
			Method = Method,
			LocalVariables = Parameters, Stack = {},
			Status = "NOT STARTED",
			
			Code = CodeAttribute,
			
			BCI = 0,
			IndexToBCI = IndexToBCI,
			BCIToIndex = BCIToIndex
		}
		return Frame
	end
end

const function JVMInitializeClass(
	self: JVMTypes.JavaVirtualMachine,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Class: JVMTypes.JavaVirtualMachineClass
): JVMTypes.JavaVirtualMachineObject?
	if Class.Status == "INITIALIZATION_ERROR" then
		error("***") -- NoClassDefFoundError
	end
	if Class.Status == "INITIALIZED" then
		return nil
	end
	Class.Status = "INITIALIZED"
	for _, Field in Class.Fields do
		if Field.File.AccessFlags["ACC_STATIC"] then
			local ConstantValue: Types.AttributeInfo
			for _, Attribute in Field.File.Attributes do
				if Attribute.Name.Value == "ConstantValue" then
					ConstantValue = Attribute
				end
			end
			
			if ConstantValue then
				const CV = ConstantValue :: Types.ConstantValueAttribute
				if CV.ConstantValue.Tag == "CONSTANT_Integer" then
					Field.Value = (CV.ConstantValue :: Types.ConstantPoolIntegerInfo).Value
				elseif CV.ConstantValue.Tag == "CONSTANT_Float" then
					Field.Value = (CV.ConstantValue :: Types.ConstantPoolFloatInfo).Value
				elseif CV.ConstantValue.Tag == "CONSTANT_Double" then
					Field.Value = (CV.ConstantValue :: Types.ConstantPoolDoubleInfo).Value
				elseif CV.ConstantValue.Tag == "CONSTANT_String" then
					Field.Value = self:CreateString(
						Thread,
						(CV.ConstantValue :: Types.ConstantPoolStringInfo).String.Value
					)
				end
			end
		end
	end
	if Class.Super then
		const Throwable = self:InitializeClass(Thread, Class.Super)
		if Throwable then
			return Throwable
		end
	end
	for _, Interface in Class.SuperInterfaces do
		const Throwable = self:InitializeClass(Thread, Interface)
		if Throwable then
			return Throwable
		end
	end
	const ClassInit = Class:GetMethod("<clinit>", "()V")
	if ClassInit then
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(ClassInit, {})
		)
		const Result = Thread:Execute()
		if Result.Exception then
			Class.Status = "INITIALIZATION_ERROR"
			return Result.Exception
		end
	end
	return nil
end

const function ClassNewObjectUninitialized(Class: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineObject
	const Fields: { [string]: JVMTypes.JavaVirtualMachineObjectField } = {}
	const Object: JVMTypes.JavaVirtualMachineObject = {
		Class = Class,
		Super = if Class.Super then Class.Super:NewObjectUninitialized() else nil,
		Fields = Fields,
		GetField = ObjectGetField,
		EntryCount = 0
	}
	for _, Field in Class.File.Fields do
		if not Field.AccessFlags["ACC_STATIC"] then
			local DefaultValue
			if
				Field.Descriptor.Value == "B" or
				Field.Descriptor.Value == "C" or
				Field.Descriptor.Value == "D" or
				Field.Descriptor.Value == "F" or
				Field.Descriptor.Value == "I" or
				Field.Descriptor.Value == "S" or
				Field.Descriptor.Value == "Z"
			then
				DefaultValue = 0
			elseif Field.Descriptor.Value == "J" then
				error("***")
			else
				DefaultValue = NULL
			end
			
			Fields[Field.Name.Value] = {
				File = Field,
				Object = Object,
				Value = DefaultValue
			}
		end
	end
	return Object
end

const function ExecInvokeStatic(Thread: JVMTypes.JavaVirtualMachineThread, Resolved: JVMTypes.JavaVirtualMachineMethod, Parameters: { JVMTypes.MethodTypes }): JVMTypes.JavaVirtualMachineObject?
	const Throwable = Thread.JavaVirtualMachine:InitializeClass(Thread, Resolved.Class)
	if Throwable then
		return Throwable
	end
	table.insert(Thread.Frames, Thread:CreateFrame(Resolved, Parameters))
	return nil
end

const function MethodSelection(Class: JVMTypes.JavaVirtualMachineClass, Method: JVMTypes.JavaVirtualMachineMethod): JVMTypes.JavaVirtualMachineMethod
	if Method.File.AccessFlags["ACC_PRIVATE"] then
		return Method
	end
	local LookingIn: JVMTypes.JavaVirtualMachineClass? = Class
	while LookingIn do
		for _, LocalMethod in LookingIn.Methods do
			if MethodOverrides2(LocalMethod, Method) then
				return LocalMethod
			end
		end
		LookingIn = LookingIn.Super
	end

	const function ScanInterfaces(Class: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineMethod?
		for _, Interface in Class.SuperInterfaces do
			const Found = Interface:GetMethod(Method.File.Name.Value, Method.File.Descriptor.Value) or ScanInterfaces(Interface)
			if Found then
				return Found
			end
		end
		if Class.Super then
			return ScanInterfaces(Class.Super)
		end
		return nil
	end
	return ScanInterfaces(Class) or error(`*** {Class.File.ThisClass.Name.Value} {Method.File.Name.Value} {Method.File.Descriptor.Value}`)
end

const function ExecInvokeVirtual(Thread: JVMTypes.JavaVirtualMachineThread, Resolved: JVMTypes.JavaVirtualMachineMethod, Parameters: { JVMTypes.MethodTypes }): JVMTypes.JavaVirtualMachineObject?
	if Parameters[0] == NULL then
		const NullPointerExceptionClass, Throwable = Thread.JavaVirtualMachine:GetClass(Thread, "java.lang.NullPointerException")
		if Throwable then
			return Throwable
		end
		if not NullPointerExceptionClass then
			error("Impossible branch")
		end
		const NullPointerException = NullPointerExceptionClass:NewObjectUninitialized()
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(
				NullPointerExceptionClass:GetMethod("<init>", "()V") or error("***"),
				{ [0] = NullPointerException }
			)
		)
		const Exec = Thread:Execute()
		if Exec.Exception then
			return Exec.Exception
		end
		return NullPointerException
	end
	if Resolved.SignaturePolymorphic then
		error("If the resolved method is not signature polymorphic (§2.9.3), then the invokevirtual instruction proceeds as follows.")
	end
	const Selected = MethodSelection((Parameters[0] :: JVMTypes.JavaVirtualMachineObject).Class, Resolved)
	table.insert(Thread.Frames, Thread:CreateFrame(Selected, Parameters))
	return nil
end

const function CreateMethodType(
	Thread: JVMTypes.JavaVirtualMachineThread,
	Class: JVMTypes.JavaVirtualMachineClass,
	Arguments: { JVMTypes.JavaVirtualMachineClass },
	Return: JVMTypes.JavaVirtualMachineClass
): (JVMTypes.JavaVirtualMachineObject?, JVMTypes.JavaVirtualMachineObject?)
	const Object = Class.JavaVirtualMachine:GetClass(Thread, "java.lang.Object", Class.DefiningLoader) or error("***")
	const MethodTypeClass, Throwable = Class.JavaVirtualMachine:GetClass(Thread, "java.lang.invoke.MethodType", Class.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not MethodTypeClass then
		error("Impossible branch")
	end
	const Throwable = Class.JavaVirtualMachine:InitializeClass(Thread, MethodTypeClass)
	if Throwable then
		return nil, Throwable
	end
	const MethodType = MethodTypeClass:NewObjectUninitialized()

	const ArgumentArray = Object:CreateArray(Thread, #Arguments) :: JVMTypes.JavaVirtualMachineArrayObjectTable
	for I = 1, #Arguments do
		ArgumentArray.Data[I - 1] = Class.JavaVirtualMachine:GetClassObject(Thread, Arguments[I])
	end

	const ClassObject, Throwable = Class.JavaVirtualMachine:GetClassObject(Thread, Return)
	if Throwable then
		return nil, Throwable
	end
	assert(ClassObject)

	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			MethodTypeClass:GetMethod("<init>", "([Ljava/lang/Class;Ljava/lang/Class;)V") or error("***"),
			{ [0] = MethodType, [1] = ArgumentArray, [2] = ClassObject }
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	return MethodType, nil
end

const function RCPResolveMethodHandle(
	Class: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Ref: Types.ConstantPoolMethodHandleInfo
): (JVMTypes.JavaVirtualMachineMethodHandle?, JVMTypes.JavaVirtualMachineObject?)
	if Ref.Reference.Tag == "CONSTANT_Methodref" then
		const RefMethodRef = Ref.Reference :: Types.ConstantPoolMethodrefInfo
		const C, Throwable = Class.JavaVirtualMachine:GetClass(Thread, RefMethodRef.Class.Name.Value, Class.DefiningLoader)
		if Throwable then
			return nil, Throwable
		end
		if not C then
			error("Impossible branch")
		end
		const R, Throwable = C:GetMethodOrJVMError(Thread, RefMethodRef.NameAndType.Name.Value, RefMethodRef.NameAndType.Descriptor.Value)
		if Throwable then
			return nil, Throwable
		end
		if not R then
			error("Impossible branch")
		end
		-- A* = parameters of R, T = return type of R
		if Ref.Kind == 7 then
			if C ~= Class or (not Subclass(Class, C)) then
				error("***")
			end
		elseif Ref.Kind == 8 then
			if R.File.Name.Value ~= "<init>"then
				error("***")
			end
		end
		if R.File.AccessFlags["ACC_PROTECTED"] then
			error("see specification")
		end
		if R.File.AccessFlags["ACC_STATIC"] then
			if Ref.Kind == 5 or Ref.Kind == 7 then
				error("***")
			end
		else
			if Ref.Kind == 6 then
				error("***")
			end
		end
		if Ref.Kind == 5 then
			error("	(C,A*)T")
		elseif Ref.Kind == 6 then
			const MethodType, Throwable = CreateMethodType(Thread, Class, R.Arguments, R.Return)
			if Throwable then
				return nil, Throwable
			end
			if not MethodType then
				error("Impossible branch")
			end
			const MethodHandleClass, Throwable = Class.JavaVirtualMachine:GetClass(Thread, "java.lang.invoke.MethodHandle", Class.DefiningLoader)
			if Throwable then
				return nil, Throwable
			end
			if not MethodHandleClass then
				error("Impossible branch")
			end
			const Throwable = Class.JavaVirtualMachine:InitializeClass(Thread, MethodHandleClass)
			if Throwable then
				return nil, Throwable
			end
			const MethodHandle = MethodHandleClass:NewObjectUninitialized()
			table.insert(
				Thread.Frames,
				Thread:CreateFrame(
					MethodHandleClass:GetMethod("<init>", "(Ljava/lang/invoke/MethodType;)V") or error("***"),
					{ [0] = MethodHandle, [1] = MethodType }
				)
			)
			const Exec = Thread:Execute()
			if Exec.Exception then
				return nil, Exec.Exception
			end
			
			const function Invoke(Frame: JVMTypes.JavaVirtualMachineThreadFrame, Parameters: { JVMTypes.JavaVirtualMachineObject })
				ExecInvokeStatic(Frame.Thread, R, Parameters :: { JVMTypes.MethodTypes })
				const ExecutedFrame = Frame.Thread:Execute()
				Frame.Return = ExecutedFrame.Return
				Frame.Exception = ExecutedFrame.Exception
			end
			
			const MethodHandle = MethodHandle :: JVMTypes.JavaVirtualMachineMethodHandle
			MethodHandle.Invoke = Invoke
			return MethodHandle, nil 
		elseif Ref.Kind == 7 then
			error("(C,A*)T")
		elseif Ref.Kind == 8 then
			error("(A*)C")
		else
			error("Impossible")
		end
	else
		error("***")
	end
end

const function JVMCreateString(self: JVMTypes.JavaVirtualMachine, Thread: JVMTypes.JavaVirtualMachineThread, String: string): (JVMTypes.JavaVirtualMachineObject?, JVMTypes.JavaVirtualMachineObject?)
	const StringClass, Throwable = self:GetClass(Thread, "java.lang.String")
	if Throwable then
		return nil, Throwable
	end
	if not StringClass then
		error("Impossible branch")
	end
	const Throwable = self:InitializeClass(Thread, StringClass)
	if Throwable then
		return nil, Throwable
	end
	const NewString = StringClass:NewObjectUninitialized()
	const StringData = EncodeStringAsCharArray(Thread, String)
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			StringClass:GetMethod("<init>", "([C)V") or error("***"),
			{ [0] = NewString, [1] = StringData }
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	return NewString, nil
end

const function RCPResolveLoadableDiscrete(
	Class: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Ref: Types.ConstantPoolInfo
): (any?, JVMTypes.JavaVirtualMachineObject?)
	local Value
	if Ref.Tag == "CONSTANT_Integer" then
		Value = (Ref :: Types.ConstantPoolIntegerInfo).Value
	elseif Ref.Tag == "CONSTANT_Float" then
		Value = (Ref :: Types.ConstantPoolFloatInfo).Value
	elseif Ref.Tag == "CONSTANT_Double" then
		Value = (Ref :: Types.ConstantPoolDoubleInfo).Value
	elseif Ref.Tag == "CONSTANT_String" then
		const String, Throwable = Class.JavaVirtualMachine:CreateString(Thread, (Ref :: Types.ConstantPoolStringInfo).String.Value)
		if Throwable then
			return nil, Throwable
		end
		Value = String
	elseif Ref.Tag == "CONSTANT_Class" then
		const RefClass, Throwable = Class.JavaVirtualMachine:GetClass(Thread, (Ref :: Types.ConstantPoolClassInfo).Name.Value, Class.DefiningLoader)
		if Throwable then
			return nil, Throwable
		end
		assert(RefClass)
		const Loaded, Throwable = Class.JavaVirtualMachine:GetClassObject(Thread, RefClass)
		if Throwable then
			return nil, Throwable
		end
		if not Loaded then
			error("Impossible branch")
		end
		Value = Loaded
	elseif Ref.Tag == "CONSTANT_MethodType" then
		const Classes, Throwable = DescriptorToClasses(Thread, Class, (Ref :: Types.MethodInfo).Descriptor.Value)
		if Throwable then
			return nil, Throwable
		end
		assert(Classes)
		Value = CreateMethodType(Thread, Class, Classes, table.remove(Classes) :: JVMTypes.JavaVirtualMachineClass)
	elseif Ref.Tag == "CONSTANT_MethodHandle" then
		const Resolved, Throwable = RCPResolveMethodHandle(Class, Thread, Ref :: Types.ConstantPoolMethodHandleInfo)
		if Throwable then
			return nil, Throwable
		end
		if not Resolved then
			error("Impossible branch")
		end
		Value = Resolved
	else
		error(Ref.Tag)
	end
	return Value, nil
end

const function RCPResolveDynamic(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number
): (JVMTypes.JavaVirtualMachineThreadFrame?, JVMTypes.JavaVirtualMachineObject?)
	local Ref = self.File.ConstantPool[Index] :: Types.ConstantPoolCommonDynamicInfo
	local Resolved: JVMTypes.JavaVirtualMachineMethodHandle
	local StaticArguments: { JVMTypes.JavaVirtualMachineObject } = {}
	for _, Attribute in self.File.Attributes do
		if Attribute.Name.Value == "BootstrapMethods" then
			const Attribute = Attribute :: Types.BootstrapMethodsAttribute
			const BootstrapMethod = Attribute.BootstrapMethods[Ref.BootstrapMethodAttrIndex]
			const Subresolved, Throwable = RCPResolveMethodHandle(self, Thread, BootstrapMethod.BootstrapMethodRef)
			if Throwable then
				return nil, Throwable
			end
			if not Subresolved then
				error("Impossible branch")
			end
			Resolved = Subresolved
			for I, Argument in BootstrapMethod.BootstrapArguments do
				const Loaded, Throwable = RCPResolveLoadableDiscrete(self, Thread, Argument)
				if Throwable then
					return nil, Throwable
				end
				StaticArguments[I] = Loaded
			end
			break
		end
	end
	const ComponentClass, Throwable = self.JavaVirtualMachine:GetClass(Thread, "java.lang.Object")
	if Throwable then
		return nil, Throwable
	end
	if not ComponentClass then
		error("Impossible branch")
	end
	const Parameters = ComponentClass:CreateArray(Thread, #StaticArguments + 3) :: JVMTypes.JavaVirtualMachineArrayObjectTable
	Parameters.Data[1] = self.JavaVirtualMachine:CreateString(Thread, Ref.NameAndType.Name.Value)
	const Classes, Throwable = DescriptorToClasses(Thread, self, Ref.NameAndType.Descriptor.Value)
	if Throwable then
		return nil, Throwable
	end
	assert(Classes)
	Parameters.Data[2] = CreateMethodType(Thread, self, Classes, table.remove(Classes) :: JVMTypes.JavaVirtualMachineClass)
	table.move(StaticArguments, 1, #StaticArguments, 3, Parameters.Data)
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			Resolved.Class:GetMethod("invokeWithArguments", "([Ljava/lang/Object;)Ljava/lang/Object;") or error("***"),
			{ [0] = Resolved, [1] = Parameters }
		)
	)
	return Thread:Execute(), nil
end

const function RCPResolveClass(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number,
	Initialize: boolean
): (JVMTypes.JavaVirtualMachineClass?, JVMTypes.JavaVirtualMachineObject?)
	const Resolved = self.ConstantPool[Index]
	if Resolved then
		return Resolved
	end

	const Ref = self.File.ConstantPool[Index] :: Types.ConstantPoolClassInfo
	const Class, Throwable = self.JavaVirtualMachine:GetClass(Thread, Ref.Name.Value, self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not Class then
		error("Impossible branch")
	end
	if Initialize then
		const Throwable = self.JavaVirtualMachine:InitializeClass(Thread, Class)
		if Throwable then
			return nil, Throwable
		end
	end
	
	self.ConstantPool[Index] = Class
	const Throwable = ClassAccessControl(Thread, Class, self)
	if Throwable then
		return nil, Throwable
	end
	return Class, nil
end

const function FillExceptionStackTrace(Thread: JVMTypes.JavaVirtualMachineThread, Thrown: JVMTypes.JavaVirtualMachineObject): JVMTypes.JavaVirtualMachineObject?
	const StackTraceField = Thrown:GetField("stackTrace", "[Ljava/lang/StackTraceElement;")
	if StackTraceField.Value ~= NULL and (StackTraceField.Value :: JVMTypes.JavaVirtualMachineArrayObjectTable).ElementCapacity > 0 then
		return nil
	end
	
	const ThrowableClass, Throwable = Thread.JavaVirtualMachine:GetClass(Thread, "java.lang.Throwable", Thrown.Class.DefiningLoader)
	if Throwable then
		return Throwable
	end
	if not ThrowableClass then
		error("Impossible branch")
	end
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			ThrowableClass:GetMethod("getStackTraceInternal", "()[Ljava/lang/StackTraceElement;") or error("***"),
			{ [0] = Thrown }
		)
	)
	const GeneratedStackTraceFrame = Thread:Execute()
	if GeneratedStackTraceFrame.Exception then
		return GeneratedStackTraceFrame.Exception
	end
	StackTraceField.Value = GeneratedStackTraceFrame.Return
	return nil	
end

const function RCPResolveInterfaceMethodRef(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number
): (JVMTypes.JavaVirtualMachineMethod?, JVMTypes.JavaVirtualMachineObject?)
	const Resolved = self.ConstantPool[Index]
	if Resolved then
		return Resolved
	end

	const Ref = self.File.ConstantPool[Index] :: Types.ConstantPoolRefCommon
	const Owner, Throwable = self.JavaVirtualMachine:GetClass(Thread, Ref.Class.Name.Value, self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not Owner then
		error("Impossible branch")
	end
	if not Owner.File.AccessFlags["ACC_INTERFACE"] then
		error("***")
	end
	local Method = Owner:GetMethod(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
	if Method then
		const Throwable = MethodAccessControl(Thread, Method, Owner, self)
		if Throwable then
			return nil, Throwable
		end
		return Method, nil
	end
	Method = (Owner.Super :: JVMTypes.JavaVirtualMachineClass):GetMethod(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
	if Method and Method.File.AccessFlags["ACC_PUBLIC"] and (not Method.File.AccessFlags["ACC_STATIC"]) then
		const Throwable = MethodAccessControl(Thread, Method, Owner, self)
		if Throwable then
			return nil, Throwable
		end
		return Method, nil
	end
	const function ScanInterfaces(Class: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineMethod?
		for _, Interface in Class.SuperInterfaces do
			const Found = Interface:GetMethod(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value) or ScanInterfaces(Interface)
			if Found then
				return Found
			end
		end
		if Class.Super then
			return ScanInterfaces(Class.Super)
		end
		return nil
	end
	Method = ScanInterfaces(Owner)
	if not Method then
		const NoSuchMethodErrorClass, Throwable = self.JavaVirtualMachine:GetClass(Thread, "java.lang.NoSuchMethodError", self.DefiningLoader)
		if Throwable then
			return nil, Throwable
		end
		if not NoSuchMethodErrorClass then
			error("Impossible branch")
		end
		const NoSuchMethodError = NoSuchMethodErrorClass:NewObjectUninitialized()
		const Message, Throwable = self.JavaVirtualMachine:CreateString(
			Thread,
			`Unable to resolve method {Ref.NameAndType.Name.Value}{Ref.NameAndType.Descriptor.Value} in class {ClassFileNameToBinaryName(Owner.File.ThisClass.Name.Value)}`
		)
		if Throwable then
			return nil, Throwable
		end
		assert(Message)
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(
				NoSuchMethodErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
				{
					[0] = NoSuchMethodError,
					[1] = Message
				}
			)
		)
		const Exec = Thread:Execute()
		if Exec.Exception then
			return nil, Exec.Exception
		end
		local FEThrowable = FillExceptionStackTrace(Thread, NoSuchMethodError)
		if FEThrowable then
			warn("TODO: SUPPRESSION")
			return nil, FEThrowable
		end
		return nil, NoSuchMethodError
	end
	return Method, nil
end

const function RCPResolveMethodRef(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number
): (JVMTypes.JavaVirtualMachineMethod?, JVMTypes.JavaVirtualMachineObject?)
	const Resolved = self.ConstantPool[Index]
	if Resolved then
		return Resolved
	end

	const Ref = self.File.ConstantPool[Index] :: Types.ConstantPoolRefCommon
	const Owner, Throwable = self.JavaVirtualMachine:GetClass(Thread, Ref.Class.Name.Value, self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not Owner then
		error("Impossible branch")
	end
	const Throwable = ClassAccessControl(Thread, Owner, self)
	if Throwable then
		return nil, Throwable
	end
	if Owner.File.AccessFlags["ACC_INTERFACE"] then
		const IncompatibleClassChangeErrorClass, Throwable = Thread.JavaVirtualMachine:GetClass(
			Thread, "java.lang.IncompatibleClassChangeError",
			self.DefiningLoader
		)
		if Throwable then
			return nil, Throwable
		end
		if not IncompatibleClassChangeErrorClass then
			error("Impossible branch")
		end
		const IncompatibleClassChangeError = IncompatibleClassChangeErrorClass:NewObjectUninitialized()
		const Message, Throwable = Thread.JavaVirtualMachine:CreateString(
			Thread,
			"Symbolic reference resolution to instance method failed (initiated by " ..
				`{ClassFileNameToBinaryName(self.File.ThisClass.Name.Value)}). ` ..
				`Owner ({ClassFileNameToBinaryName(Owner.File.ThisClass.Name.Value)}) is an interface for method ` ..
				`{Ref.NameAndType.Name.Value}{Ref.NameAndType.Descriptor.Value}`
		)
		if Throwable then
			return nil, Throwable
		end
		assert(Message)
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(
				IncompatibleClassChangeErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
				{
					[0] = IncompatibleClassChangeError,
					[1] = Message
				}
			)
		)
		const Exec = Thread:Execute()
		if Exec.Exception then
			return nil, Exec.Exception
		end
		const FEThrowable = FillExceptionStackTrace(Thread, IncompatibleClassChangeError)
		if FEThrowable then
			warn("TODO: SUPPRESSION")
			return nil, FEThrowable
		end
		return nil, IncompatibleClassChangeError
	end
	local Method: JVMTypes.JavaVirtualMachineMethod?
	local LookingIn: JVMTypes.JavaVirtualMachineClass? = Owner
	while LookingIn do
		Method = LookingIn:GetMethod(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
		if not Method then
			LookingIn = LookingIn.Super
		else
			if Method.SignaturePolymorphic then
				error("If C declares exactly one method with the name specified by the method reference, and the declaration is a signature polymorphic method (§2.9.3), then method lookup succeeds. The descriptor specified by the method reference is resolved, as if by resolution of an unresolved symbolic reference to a method type (§5.4.3.5).")
			end
			local Throwable = MethodAccessControl(Thread, Method, LookingIn, self)
			if Throwable then
				return nil, Throwable
			end
			self.ConstantPool[Index] = Method
			return Method, nil
		end	
	end
	const function ScanInterfaces(Class: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineMethod?
		for _, Interface in Class.SuperInterfaces do
			Method = Interface:GetMethod(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value) or ScanInterfaces(Interface)
			if Method then
				return Method
			end
		end
		if Class.Super then
			return ScanInterfaces(Class.Super)
		end
		return nil
	end
	Method = ScanInterfaces(Owner)
	if not Method then
		const NoSuchMethodErrorClass, Throwable = self.JavaVirtualMachine:GetClass(Thread, "java.lang.NoSuchMethodError", self.DefiningLoader)
		if Throwable then
			return nil, Throwable
		end
		if not NoSuchMethodErrorClass then
			error("Impossible branch")
		end
		const NoSuchMethodError = NoSuchMethodErrorClass:NewObjectUninitialized()
		const Message, Throwable = self.JavaVirtualMachine:CreateString(
			Thread,
			`Unable to resolve method {Ref.NameAndType.Name.Value}{Ref.NameAndType.Descriptor.Value} in class {ClassFileNameToBinaryName(Owner.File.ThisClass.Name.Value)}`
		)
		if Throwable then
			return nil, Throwable
		end
		assert(Message)
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(
				NoSuchMethodErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
				{
					[0] = NoSuchMethodError,
					[1] = Message
				}
			)
		)
		const Exec = Thread:Execute()
		if Exec.Exception then
			return nil, Exec.Exception
		end
		local FEThrowable = FillExceptionStackTrace(Thread, NoSuchMethodError)
		if FEThrowable then
			warn("TODO: SUPPRESSION")
			return nil, FEThrowable
		end
		return nil, NoSuchMethodError
	end
	self.ConstantPool[Index] = Method
	return Method, nil
end

const function RCPResolveFieldRef(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number
): (JVMTypes.JavaVirtualMachineField?, JVMTypes.JavaVirtualMachineObject?)
	const Resolved = self.ConstantPool[Index]
	if Resolved then
		return Resolved
	end

	const Ref = self.File.ConstantPool[Index] :: Types.ConstantPoolRefCommon
	const Owner, Throwable = self.JavaVirtualMachine:GetClass(Thread, Ref.Class.Name.Value, self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not Owner then
		error("Impossible branch")
	end
	const Throwable = self.JavaVirtualMachine:InitializeClass(Thread, Owner)
	if Throwable then
		return nil, Throwable
	end
	const Throwable = ClassAccessControl(Thread, Owner, self)
	if Throwable then
		return nil, Throwable
	end
	const Field: JVMTypes.JavaVirtualMachineField? = Owner:GetField(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
	if Field then
		FieldAccessControl(Field, Owner, self)
		self.ConstantPool[Index] = Field
		return Field, nil
	end
	const function CheckInterfaces(Class: JVMTypes.JavaVirtualMachineClass): JVMTypes.JavaVirtualMachineField?
		for _, Interface in Class.SuperInterfaces do
			const Field = Interface:GetField(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value) or
				CheckInterfaces(Interface)
			if Field then
				return Field
			end
		end
		return nil
	end
	const Field = CheckInterfaces(Owner)
	if Field then
		FieldAccessControl(Field, Field.Class, self)
		self.ConstantPool[Index] = Field
		return Field, nil
	end
	local LookingIn: JVMTypes.JavaVirtualMachineClass? = Owner
	while LookingIn do
		const Field = LookingIn:GetField(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
		if Field then
			FieldAccessControl(Field, LookingIn, self)
			self.ConstantPool[Index] = Field
			return Field, nil
		end
		LookingIn = LookingIn.Super
	end
	
	const NoSuchFieldErrorClass, Throwable = self.JavaVirtualMachine:GetClass(Thread, "java.lang.NoSuchFieldError", self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not NoSuchFieldErrorClass then
		error("Impossible branch")
	end
	const NoSuchFieldError = NoSuchFieldErrorClass:NewObjectUninitialized()
	const Message, Throwable = self.JavaVirtualMachine:CreateString(
		Thread,
		`Unable to resolve field {Ref.NameAndType.Name.Value} ({Ref.NameAndType.Descriptor.Value}) in class {ClassFileNameToBinaryName(Owner.File.ThisClass.Name.Value)}`
	)
	if Throwable then
		return nil, Throwable
	end
	assert(Message)
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			NoSuchFieldErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
			{
				[0] = NoSuchFieldError,
				[1] = Message
			}
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	local FEThrowable = FillExceptionStackTrace(Thread, NoSuchFieldError)
	if FEThrowable then
		warn("TODO: SUPPRESSION")
		return nil, FEThrowable
	end
	return nil, NoSuchFieldError
end

const function RCPResolveLoadable(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Index: number
): (any?, JVMTypes.JavaVirtualMachineObject?)
	const Resolved = self.ConstantPool[Index]
	if Resolved then
		return Resolved
	end

	local Value, Throwable = RCPResolveLoadableDiscrete(self, Thread, self.File.ConstantPool[Index])
	if Throwable then
		return nil, Throwable
	end
	self.ConstantPool[Index] = Value
	return Value, nil
end

const function ClassGetField(
	self: JVMTypes.JavaVirtualMachineClass,
	Name: string,
	Descriptor: string
): JVMTypes.JavaVirtualMachineField?
	const FoundField = self.Fields[Name]
	if FoundField and FoundField.File.Descriptor.Value == Descriptor then
		return FoundField
	end
	return nil
end

const function ClassGetMethod(
	self: JVMTypes.JavaVirtualMachineClass,
	Name: string,
	Descriptor: string
): JVMTypes.JavaVirtualMachineMethod?
	local FoundMethod: JVMTypes.JavaVirtualMachineMethod? = nil
	for _, Method in self.Methods do
		if Method.File.Name.Value == Name and Method.File.Descriptor.Value == Descriptor then
			FoundMethod = Method
		end
	end
	return FoundMethod
end

const function ClassGetMethodOrJVMError(
	self: JVMTypes.JavaVirtualMachineClass,
	Thread: JVMTypes.JavaVirtualMachineThread,
	Name: string,
	Descriptor: string
): (JVMTypes.JavaVirtualMachineMethod?, JVMTypes.JavaVirtualMachineObject?)
	const Method = self:GetMethod(Name, Descriptor)
	if Method then
		return Method, nil
	end
	const NoSuchMethodErrorClass, Throwable = self.JavaVirtualMachine:GetClass(Thread, "java.lang.NoSuchMethodError", self.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not NoSuchMethodErrorClass then
		error("Impossible branch")
	end
	const NoSuchMethod = NoSuchMethodErrorClass:NewObjectUninitialized()
	const Message, Throwable = self.JavaVirtualMachine:CreateString(Thread, `Unable to resolve method {Name}{Descriptor} in class {ClassFileNameToBinaryName(self.File.ThisClass.Name.Value)}`)
	if Throwable then
		return nil, Throwable
	end
	assert(Message)
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			NoSuchMethodErrorClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
			{
				[0] = NoSuchMethod,
				[1] = Message 
		}
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	return nil, NoSuchMethod
end

const function ExceptionCheck(Frame: JVMTypes.JavaVirtualMachineThreadFrameJVM, BCI: number, Exception: JVMTypes.JavaVirtualMachineClass): (number?, JVMTypes.JavaVirtualMachineObject?)
	for _, ExceptionHandler in Frame.Code.ExceptionTable do
		if BCI >= ExceptionHandler.StartPC and BCI <= ExceptionHandler.EndPC then
			if not ExceptionHandler.CatchType then
				return ExceptionHandler.HandlerPC, nil
			else
				const CatchingClass, Throwable = Frame.Method.Class.JavaVirtualMachine:GetClass(
					Frame.Thread,
					ExceptionHandler.CatchType.Name.Value,
					Frame.Method.Class.DefiningLoader
				)
				if Throwable then
					return nil, Throwable
				end
				if not CatchingClass then
					error("Impossible branch")
				end
				if Subclass(Exception, CatchingClass) or Exception == CatchingClass then
					return ExceptionHandler.HandlerPC, nil
				end
			end
		end
	end
	return nil, nil
end

const function ClassCreateDescriptor(
	self: JVMTypes.JavaVirtualMachineClass
): string
	if self.Type == "CLASS" then
		return `L{self.File.ThisClass.Name.Value};`
	else
		error(self.Type)
	end
end

const function JVMSkeletonClass(
	self: JVMTypes.JavaVirtualMachine,
	File: Types.ClassFile
): JVMTypes.JavaVirtualMachineClass
	const Class: JVMTypes.JavaVirtualMachineClass = {
		File = File,
		JavaVirtualMachine = self,
		SuperInterfaces = {},
		Status = "DERIVATION",
		Fields = {},
		GetField = ClassGetField,
		Methods = {},
		GetMethod = ClassGetMethod,
		GetMethodOrJVMError = ClassGetMethodOrJVMError,
		ConstantPool = {},
		ResolveDynamic = RCPResolveDynamic,
		ResolveClass = RCPResolveClass,
		ResolveMethodRef = RCPResolveMethodRef,
		ResolveInterfaceMethodRef = RCPResolveInterfaceMethodRef,
		ResolveFieldRef = RCPResolveFieldRef,
		ResolveLoadable = RCPResolveLoadable,
		NewObjectUninitialized = ClassNewObjectUninitialized,
		CreateArray = ClassCreateArray,
		CreateDescriptor = ClassCreateDescriptor,
		Type = "CLASS"
	}
	return Class
end

const function RepresentationOf(Class: JVMTypes.JavaVirtualMachineClass, Of: JVMTypes.JavaVirtualMachineClass): boolean
	if Class == Of or Subclass(Class, Of) then
		return true
	end
	if Of.File.AccessFlags.ACC_INTERFACE then
		const function CheckInterfaces(Class: JVMTypes.JavaVirtualMachineClass): boolean
			for _, Interface in Class.SuperInterfaces do
				if Interface == Of or CheckInterfaces(Interface) then
					return true
				end
			end
			return (Class.Super and CheckInterfaces(Class.Super)) or false
		end
		return CheckInterfaces(Class)
	end
	if Class.File.ThisClass.Name.Value == "ARRAY_CLASS" and Of.File.ThisClass.Name.Value == "ARRAY_CLASS" then
		return RepresentationOf(
			(Class :: JVMTypes.JavaVirtualMachineArrayClass).ComponentClass,
			(Of :: JVMTypes.JavaVirtualMachineArrayClass).ComponentClass
		)
	end
	return false
end

const function JVMDeriveClassSkeleton(
	self: JVMTypes.JavaVirtualMachine,
	Thread: JVMTypes.JavaVirtualMachineThread?,
	Class: JVMTypes.JavaVirtualMachineClass,
	Loader: JVMTypes.JavaVirtualMachineObject?
): (JVMTypes.JavaVirtualMachineClass?, JVMTypes.JavaVirtualMachineObject?)
	if Class.File.SuperClass then
		const Super, Throwable = self:GetClass(Thread, Class.File.SuperClass.Name.Value, Loader)
		if Throwable then
			return nil, Throwable
		end
		if not Super then
			error("Impossible branch")
		end
		if Thread then
			const Throwable = ClassAccessControl(Thread, Super, Class)
			if Throwable then
				return nil, Throwable
			end
		end
		if Super.File.AccessFlags["ACC_INTERFACE"] or Super.File.AccessFlags["ACC_FINAL"] then
			error("***") -- IncompatibleClassChangeError
		end
		local PermittedSubclasses: Types.AttributeInfo? = nil
		for _, Attribute in Super.File.Attributes do
			if Attribute.Name.Value == "PermittedSubclasses" then
				PermittedSubclasses = Attribute
			end
		end
		if PermittedSubclasses then
			warn("COMPLIANCE: SEE 5.3.5.3")
		end
		local CheckingClass: JVMTypes.JavaVirtualMachineClass? = Super
		while CheckingClass do
			for _, Method in Class.File.Methods do
				for _, OtherMethod in CheckingClass.File.Methods do
					if
						OtherMethod.AccessFlags["ACC_FINAL"] and
						MethodOverrides(Method, Class.File :: Types.ClassFile, OtherMethod, CheckingClass.File)
					then
						error("***") -- IncompatibleClassChangeError
					end
				end
			end
			CheckingClass = CheckingClass.Super
		end
		Class.Super = Super
	end
	for I, Interface in Class.File.Interfaces do
		const Interface, Throwable = self:GetClass(Thread, Interface.Name.Value, Loader)
		if Throwable then
			return nil, Throwable
		end
		if not Interface then
			error("Impossible branch")
		end
		if Thread then
			const Throwable = ClassAccessControl(Thread, Interface, Class)
			if Throwable then
				return nil, Throwable
			end
		end
		if not Interface.File.AccessFlags["ACC_INTERFACE"] then
			error("***") -- IncompatibleClassChangeError
		end
		local PermittedSubclasses: Types.AttributeInfo? = nil
		for _, Attribute in Interface.File.Attributes do
			if Attribute.Name.Value == "PermittedSubclasses" then
				PermittedSubclasses = Attribute
			end
		end
		if PermittedSubclasses then
			error("***") -- COMPLIANCE: SEE 5.3.5.4
		end
		Class.SuperInterfaces[I] = Interface
	end
	for _, Field in Class.File.Fields do
		if Field.AccessFlags["ACC_STATIC"] then
			local DefaultValue
			if
				Field.Descriptor.Value == "B" or
				Field.Descriptor.Value == "C" or
				Field.Descriptor.Value == "D" or
				Field.Descriptor.Value == "F" or
				Field.Descriptor.Value == "I" or
				Field.Descriptor.Value == "S" or
				Field.Descriptor.Value == "Z"
			then
				DefaultValue = 0
			elseif Field.Descriptor.Value == "J" then
				DefaultValue = NULL
				warn("Long Field")
			else
				DefaultValue = NULL
			end

			Class.Fields[Field.Name.Value] = {
				File = Field,
				Class = Class,
				Value = DefaultValue
			}
		end
	end
	for I, Method in Class.File.Methods do
		local Execute: (self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame) -> ()
		if Method.AccessFlags["ACC_NATIVE"] then
			const function NativeExecute(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
				for _, Attribute in self.File.Attributes do
					if Attribute.Name.Value == "ECAMSNativePreLink" then
						const Link = ((Attribute :: any).PreLink :: (self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame) -> ())
						return Link(self, Frame)
					end
				end
				
				const Path = string.split(self.Class.File.ThisClass.Name.Value, "/")
				local ModuleInstance = script
				for _, Element in Path do
					ModuleInstance = ModuleInstance:FindFirstChild(Element)
					if not ModuleInstance then
						warn(self.Class.File.ThisClass.Name.Value)
						error("***") -- UnsatisfiedLinkError
					end
				end
				const OK, Module = pcall(require, ModuleInstance :: any)
				if not OK then
					error("***") -- UnsatisfiedLinkError
				end
				const FunctionDescriptor = `{self.File.Name.Value}.{self.File.Descriptor.Value}`
				const Function: ((self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame) -> ()?) = Module[FunctionDescriptor]
				if not Function then
					warn(FunctionDescriptor)
					error("***") -- UnsatisfiedLinkError
				end

				Function(self,Frame)
				return
			end
			Execute = NativeExecute
		else
			local Alpha = 0
			const function JVMExecute(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrameJVM)
				const WrapAround = buffer.create(4)
				const function PopParameters(StartOffset: number, ParameterTypes: { JVMTypes.JavaVirtualMachineClass }): { JVMTypes.MethodTypes }
					const Parameters: { JVMTypes.MethodTypes } = {}
					for I, _ in ParameterTypes do
						Parameters[I] = table.remove(Frame.Stack)
					end
					const FixedParameters: { JVMTypes.MethodTypes } = {}
					local Offset = StartOffset
					for I = #ParameterTypes, 1, -1 do
						FixedParameters[Offset] = Parameters[I]
						const Type = ParameterTypes[(#ParameterTypes - I) + 1]
						if Type == Frame.Thread.JavaVirtualMachine.PrimitiveDOUBLE or Type == Frame.Thread.JavaVirtualMachine.PrimitiveLONG then
							Offset += 2
						else
							Offset += 1
						end
					end
					return FixedParameters
				end

				if Frame.BCI == -1 then
					Frame.Status = "COMPLETE"
					return
				end
				local Index = Frame.BCIToIndex[Frame.BCI]

				const function HandleException(Thrown: JVMTypes.JavaVirtualMachineObject, BCI: number): boolean
					const Handler = ExceptionCheck(Frame, BCI, Thrown.Class)
					if Handler then
						Frame.Exception = nil
						Index = Frame.BCIToIndex[Handler]
						table.insert(Frame.Stack, Thrown)
						return false
					end
					const FEThrowable = FillExceptionStackTrace(Frame.Thread, Thrown)
					if FEThrowable then
						warn("TODO: SUPPRESSION")
						return HandleException(FEThrowable, BCI)
					end
					Frame.Status = "COMPLETE"
					Frame.Exception = Thrown
					return true
				end

				while Index <= #Frame.IndexToBCI do
					Frame.BCI = Frame.IndexToBCI[Index]
					if
						Frame.Thread.Suspended > -1 and
						Frame.Thread.JavaVirtualMachine.Debugging and
						Frame.Thread.JavaVirtualMachine.Debugging.Monitor.SINGLE_STEP
					then
						for Monitor, _ in Frame.Thread.JavaVirtualMachine.Debugging.Monitor.SINGLE_STEP :: { [JVMTypes.EventMonitor]: boolean } do
							for _, Modifier in Monitor.Modifiers do
								error(Modifier.Kind)
							end
							const Data = BufferWriter(28)
							Data.Endian = "BIG"
							if Monitor.SuspendPolicy == "ALL" then
								Data:WriteFixed("I8", 2)
								for Thread, _ in Frame.Thread.JavaVirtualMachine.Threads do
									Thread.Suspended += 1
								end
							elseif Monitor.SuspendPolicy == "EVENT_THREAD" then
								Data:WriteFixed("I8", 1)
								Frame.Thread.Suspended += 1
							else
								Data:WriteFixed("I8", 0)
							end
							Data:WriteFixed("I32", 1)
							Data:WriteFixed("I8", JDWP_EventKind_SINGLE_STEP)
							const RequestID = Frame.Thread.JavaVirtualMachine.Debugging.IDs.Requests.Values[Monitor]
							Data:WriteFixed("I32", RequestID)
							Data:WriteFixed("I32", InsertIntoReclaimable(Frame.Thread.JavaVirtualMachine.Debugging.IDs.Objects, Frame.Thread.BackingThread))
							Frame.Thread.JavaVirtualMachine.Debugging:WriteJDWPLocation(Data, Frame.Method.Class, Frame.Method, Frame.BCI)
							const CompositeID = math.random(0, 2^31 - 1)
							--warn(CompositeID)
							Frame.Thread.JavaVirtualMachine.Debugging.Server:SendCommand(CompositeID, 0, 64, 100, Data:AsBuffer())
						end
					end
					
					if
						Frame.Thread.Suspended > -1 and
						Frame.Thread.JavaVirtualMachine.Debugging and
						Frame.Thread.JavaVirtualMachine.Debugging.Monitor.BREAKPOINT
					then
						for Monitor, _ in Frame.Thread.JavaVirtualMachine.Debugging.Monitor.BREAKPOINT :: { [JVMTypes.EventMonitor]: boolean } do
							local Skip = false
							for _, Modifier in Monitor.Modifiers do
								if Modifier.Kind == "LocationOnly" then
									const Modifier = Modifier :: JVMTypes.EventModifierLocationOnly
									if Modifier.Location.Method ~= self or Modifier.Location.Class ~= self.Class or Modifier.Location.Location ~= Frame.BCI then
										Skip = true
										break
									end
								else
									error(Modifier.Kind)
								end
							end
							if Skip then
								continue
							end
							const Data = BufferWriter(31)
							Data.Endian = "BIG"
							if Monitor.SuspendPolicy == "ALL" then
								Data:WriteFixed("I8", 2)
								for Thread, _ in Frame.Thread.JavaVirtualMachine.Threads do
									Thread.Suspended += 1
								end
							elseif Monitor.SuspendPolicy == "EVENT_THREAD" then
								Data:WriteFixed("I8", 1)
								Frame.Thread.Suspended += 1
							else
								Data:WriteFixed("I8", 0)
							end
							Data:WriteFixed("I32", 1)
							Data:WriteFixed("I8", JDWP_EventKind_BREAKPOINT)
							const RequestID = Frame.Thread.JavaVirtualMachine.Debugging.IDs.Requests.Values[Monitor]
							Data:WriteFixed("I32", RequestID)
							Data:WriteFixed("I32", InsertIntoReclaimable(Frame.Thread.JavaVirtualMachine.Debugging.IDs.Objects, Frame.Thread.BackingThread))
							Frame.Thread.JavaVirtualMachine.Debugging:WriteJDWPLocation(Data, Frame.Method.Class, Frame.Method, Frame.BCI)
							const CompositeID = math.random(0, 2^31 - 1)
							--warn(CompositeID)
							Frame.Thread.JavaVirtualMachine.Debugging.Server:SendCommand(CompositeID, 0, 64, 100, Data:AsBuffer())
						end
					end

					if Alpha % 100000 == 0 then
						task.wait()
					end
					Alpha += 1
					
					if Frame.Thread.Suspended > 0 then
						warn("JR Y", Frame.Thread.Suspended)
						coroutine.yield()

						if Frame.BCI == -1 then
							Frame.Status = "COMPLETE"
							return
						end
						Index = Frame.BCIToIndex[Frame.BCI]
					end

					const Instruction = Frame.Code.Code[Frame.BCI]
					--print(string.rep(" ", #Frame.Thread.Frames)..Class.File.ThisClass.Name.Value, Method.Name.Value, Method.Descriptor.Value, Instruction.Opcode.Mnemonic, `\{{table.concat(Instruction.Operands, ", ")}}`, #Frame.Stack)
					if
						Instruction.Opcode.Mnemonic == "iload" or
						Instruction.Opcode.Mnemonic == "aload" or
						Instruction.Opcode.Mnemonic == "dload" or
						Instruction.Opcode.Mnemonic == "fload"
					then
						table.insert(Frame.Stack, Frame.LocalVariables[Instruction.Operands[1]])
					elseif
						Instruction.Opcode.Mnemonic == "istore" or
						Instruction.Opcode.Mnemonic == "astore" or
						Instruction.Opcode.Mnemonic == "dstore" or
						Instruction.Opcode.Mnemonic == "fstore"
					then
						Frame.LocalVariables[Instruction.Operands[1]] = table.remove(Frame.Stack)
					elseif Instruction.Opcode.Mnemonic == "bipush" or Instruction.Opcode.Mnemonic == "sipush" then
						table.insert(Frame.Stack, Instruction.Operands[1])
					elseif Instruction.Opcode.Mnemonic == "dconst_0" then
						table.insert(Frame.Stack, 0)
					elseif Instruction.Opcode.Mnemonic == "dconst_1" then
						table.insert(Frame.Stack, 1)
					elseif Instruction.Opcode.Mnemonic == "fconst_1" then
						table.insert(Frame.Stack, 1)
					elseif Instruction.Opcode.Mnemonic == "aconst_null" then
						table.insert(Frame.Stack, NULL :: JVMTypes.JavaVirtualMachineObject)
					elseif Instruction.Opcode.Mnemonic == "ldc" or Instruction.Opcode.Mnemonic == "ldc2_w" or Instruction.Opcode.Mnemonic == "ldc_w" then
						const Load, Throwable = self.Class:ResolveLoadable(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Load then
							error("Impossible branch")
						end
						table.insert(Frame.Stack, Load)
					elseif Instruction.Opcode.Mnemonic == "if_icmpge" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 >= V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_icmpgt" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 > V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_icmplt" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 < V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_icmple" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 <= V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_icmpne" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 ~= V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_icmpeq" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 == V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "dcmpg" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 > V2 then
							table.insert(Frame.Stack, 1)
						elseif V1 == V2 then
							table.insert(Frame.Stack, 0)
						elseif V1 < V2 then
							table.insert(Frame.Stack, -1)
						else
							error("***")
						end
					elseif Instruction.Opcode.Mnemonic == "dcmpl" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						if V1 > V2 then
							table.insert(Frame.Stack, 1)
						elseif V1 == V2 then
							table.insert(Frame.Stack, 0)
						elseif V1 < V2 then
							table.insert(Frame.Stack, -1)
						else
							error("***")
						end
					elseif Instruction.Opcode.Mnemonic == "if_acmpne" then
						const V2 = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject | JVMTypes.JavaVirtualMachineArrayObject
						const V1 = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject | JVMTypes.JavaVirtualMachineArrayObject
						if V1 ~= V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "if_acmpeq" then
						const V2 = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject | JVMTypes.JavaVirtualMachineArrayObject
						const V1 = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject | JVMTypes.JavaVirtualMachineArrayObject
						if V1 == V2 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "iflt" then
						const V = table.remove(Frame.Stack) :: number
						if V < 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifgt" then
						const V = table.remove(Frame.Stack) :: number
						if V > 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifeq" then
						const V = table.remove(Frame.Stack) :: number
						if V == 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifge" then
						const V = table.remove(Frame.Stack) :: number
						if V >= 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifle" then
						const V = table.remove(Frame.Stack) :: number
						if V <= 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifne" then
						const V = table.remove(Frame.Stack) :: number
						if V ~= 0 then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifnonnull" then
						const V = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						if V ~= NULL then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "ifnull" then
						const V = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						if V == NULL then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "goto" then
						Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
						continue
					elseif Instruction.Opcode.Mnemonic == "iinc" then
						const Result = Frame.LocalVariables[Instruction.Operands[1]] :: number + Instruction.Operands[2]
						buffer.writeu32(WrapAround, 0, Result)
						Frame.LocalVariables[Instruction.Operands[1]] = buffer.readi32(WrapAround, 0)
					elseif Instruction.Opcode.Mnemonic == "iand" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.band(V1, V2))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "ixor" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.bxor(V1, V2))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "ior" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.bor(V1, V2))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "ishr" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.arshift(V1, bit32.band(V2, 0b11111)))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "ishl" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.lshift(V1, bit32.band(V2, 0b11111)))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "iushr" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, bit32.rshift(V1, bit32.band(V2, 0b11111)))
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "iadd" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V1 + V2)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "isub" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V1 - V2)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "imul" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V1 * V2)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "idiv" then
						const V2 = table.remove(Frame.Stack) :: number
						if V2 == 0 then
							const ArithmeticExceptionClass, Throwable = Class.JavaVirtualMachine:GetClass(
								Frame.Thread,
								"java.lang.ArithmeticException",
								Class.DefiningLoader
							)
							if Throwable then
								Frame.Exception = Throwable
								error("EXCEPTIONS!")
							end
							if not ArithmeticExceptionClass then
								error("Impossible branch")
							end
							const ArithmeticException = ArithmeticExceptionClass:NewObjectUninitialized()
							const String, Throwable = Class.JavaVirtualMachine:CreateString(Frame.Thread, "/ by zero")
							if Throwable then
								Frame.Exception = Throwable
								error("EXCEPTIONS!")
							end
							if not String then
								error("Impossible branch")
							end
							table.insert(
								Frame.Thread.Frames,
								Frame.Thread:CreateFrame(
									ArithmeticExceptionClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
									{ [0] = ArithmeticException, [1] = String }
								)
							)
							const Exec = Frame.Thread:Execute()
							if Exec.Exception then
								error("*")
							end
							error("*")
						end
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V1 / V2)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "irem" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V1 - math.floor(V1 / V2) * V2)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "ineg" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, -V)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "fadd" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writef32(WrapAround, 0, V1 + V2)
						table.insert(Frame.Stack, buffer.readf32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "fdiv" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						buffer.writef32(WrapAround, 0, V1 / V2)
						table.insert(Frame.Stack, buffer.readf32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "dadd" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, V1 + V2)
					elseif Instruction.Opcode.Mnemonic == "dsub" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, V1 - V2)
					elseif Instruction.Opcode.Mnemonic == "dmul" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, V1 * V2)
					elseif Instruction.Opcode.Mnemonic == "ddiv" then
						const V2 = table.remove(Frame.Stack) :: number
						const V1 = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, V1 / V2)
					elseif Instruction.Opcode.Mnemonic == "dneg" then
						const V = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, -V)
					elseif Instruction.Opcode.Mnemonic == "i2d" then
					elseif Instruction.Opcode.Mnemonic == "d2i" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writei32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "f2i" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writei32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readi32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "i2c" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readu16(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "i2f" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writef32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readf32(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "i2s" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readi16(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "i2b" then
						const V = table.remove(Frame.Stack) :: number
						buffer.writeu32(WrapAround, 0, V)
						table.insert(Frame.Stack, buffer.readi8(WrapAround, 0))
					elseif Instruction.Opcode.Mnemonic == "getstatic" then
						const Resolved, Throwable = Class:ResolveFieldRef(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						table.insert(Frame.Stack, Resolved.Value)
					elseif Instruction.Opcode.Mnemonic == "putstatic" then
						const Resolved, Throwable = Class:ResolveFieldRef(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							Frame.Exception = Throwable
							warn("EXCEPTIONS!")
							error("*")
						end
						if not Resolved then
							error("Impossible branch")
						end
						Resolved.Value = table.remove(Frame.Stack)
					elseif Instruction.Opcode.Mnemonic == "putfield" then
						const Value = table.remove(Frame.Stack)
						const Object = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						const Ref = Class.File.ConstantPool[Instruction.Operands[1]] :: Types.ConstantPoolFieldrefInfo
						const Field = Object:GetField(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
						Field.Value = Value
					elseif Instruction.Opcode.Mnemonic == "getfield" then
						const Object = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						const Ref = Class.File.ConstantPool[Instruction.Operands[1]] :: Types.ConstantPoolFieldrefInfo
						const Field = Object:GetField(Ref.NameAndType.Name.Value, Ref.NameAndType.Descriptor.Value)
						table.insert(Frame.Stack, Field.Value)
					elseif Instruction.Opcode.Mnemonic == "arraylength" then
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObject
						table.insert(Frame.Stack, Array.ElementCapacity)
					elseif Instruction.Opcode.Mnemonic == "dastore" then
						const Value = table.remove(Frame.Stack) :: number
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						buffer.writef64(Array.Data, Index * 8, Value)
					elseif Instruction.Opcode.Mnemonic == "iastore" then
						const Value = table.remove(Frame.Stack) :: number
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						buffer.writei32(Array.Data, Index * 4, Value)
					elseif Instruction.Opcode.Mnemonic == "castore" then
						const Value = table.remove(Frame.Stack) :: number
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						buffer.writeu16(Array.Data, Index * 2, Value)
					elseif Instruction.Opcode.Mnemonic == "bastore" then
						const Value = table.remove(Frame.Stack) :: number
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						if (Array.Class:: JVMTypes.JavaVirtualMachineArrayClass).ComponentClass == Class.JavaVirtualMachine.PrimitiveBOOLEAN then
							buffer.writebits(Array.Data, Index, 1, Value)
						else
							buffer.writei8(Array.Data, Index, Value)
						end
					elseif Instruction.Opcode.Mnemonic == "sastore" then
						const Value = table.remove(Frame.Stack) :: number
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						buffer.writei16(Array.Data, Index * 2, Value)
					elseif Instruction.Opcode.Mnemonic == "aastore" then
						const Value = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectTable
						if Array == NULL then
							error("**")
						end
						if Index < 0 or Index >= Array.ElementCapacity then
							error("**")
						end
						if Value ~= NULL and (not RepresentationOf(Value.Class, Array.Class.ComponentClass)) then
							const ArrayStoreExceptionClass, Throwable = Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.ArrayStoreException", Class.DefiningLoader)
							if Throwable then
								if HandleException(Throwable, Frame.BCI) then
									return
								end
								continue
							end
							if not ArrayStoreExceptionClass then
								error("Impossible branch")
							end
							const ArrayStoreException = ArrayStoreExceptionClass:NewObjectUninitialized()
							const Message, Throwable = Class.JavaVirtualMachine:CreateString(
								Frame.Thread,
								`Cannot store element of type {ClassFileNameToBinaryName(Value.Class.File.ThisClass.Name.Value)} in array with component type {ClassFileNameToBinaryName(Array.Class.ComponentClass.File.ThisClass.Name.Value)}`
							)
							if Throwable then
								if HandleException(Throwable, Frame.BCI) then
									return
								end
								continue
							end
							assert(Message)
							table.insert(
								Frame.Thread.Frames,
								Frame.Thread:CreateFrame(
									ArrayStoreExceptionClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
									{
										[0] = ArrayStoreException,
										[1] = Message
									}
								)
							)
							const Exec = Frame.Thread:Execute()
							if Exec.Exception then
								if HandleException(Exec.Exception, Frame.BCI) then
									return
								end
								continue
							end
							if HandleException(ArrayStoreException, Frame.BCI) then
								return
							end
							continue
						end
						Array.Data[Index] = Value
					elseif Instruction.Opcode.Mnemonic == "caload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						table.insert(Frame.Stack, buffer.readu16(Array.Data, Index * 2))
					elseif Instruction.Opcode.Mnemonic == "daload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						table.insert(Frame.Stack, buffer.readf64(Array.Data, Index * 8))
					elseif Instruction.Opcode.Mnemonic == "saload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						table.insert(Frame.Stack, buffer.readi16(Array.Data, Index * 2))
					elseif Instruction.Opcode.Mnemonic == "baload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						if (Array.Class:: JVMTypes.JavaVirtualMachineArrayClass).ComponentClass == Class.JavaVirtualMachine.PrimitiveBOOLEAN then
							table.insert(Frame.Stack, buffer.readbits(Array.Data, Index, 1))
						else
							table.insert(Frame.Stack, buffer.readi8(Array.Data, Index))
						end
					elseif Instruction.Opcode.Mnemonic == "iaload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
						table.insert(Frame.Stack, buffer.readi32(Array.Data, Index * 4))
					elseif Instruction.Opcode.Mnemonic == "aaload" then
						const Index = table.remove(Frame.Stack) :: number
						const Array = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineArrayObjectTable
						if Array == NULL then
							error('*')
						end
						if Index >= Array.ElementCapacity then
							const ArrayIndexOutOfBoundsExceptionClass, Throwable = Class.JavaVirtualMachine:GetClass(
								Frame.Thread, "java.lang.ArrayIndexOutOfBoundsException",
								Class.DefiningLoader
							)
							if Throwable then
								error("*")
							end
							if not ArrayIndexOutOfBoundsExceptionClass then
								error("Impossible branch")
							end
							const ArrayIndexOutOfBoundsException = ArrayIndexOutOfBoundsExceptionClass:NewObjectUninitialized()
							const Message, Throwable = Class.JavaVirtualMachine:CreateString(
								Frame.Thread, `Index {Index} out of bounds for capacity {Array.ElementCapacity}`
							)
							if Throwable then
								error("*")
							end
							assert(Message)
							table.insert(
								Frame.Thread.Frames,
								Frame.Thread:CreateFrame(
									ArrayIndexOutOfBoundsExceptionClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
									{
										[0] = ArrayIndexOutOfBoundsException,
										[1] = Message
									}
								)
							)
							const Exec = Frame.Thread:Execute()
							if Exec.Exception then
								if HandleException(Exec.Exception, Frame.BCI) then
									return
								end
								continue
							end
							if HandleException(ArrayIndexOutOfBoundsException, Frame.BCI) then
								return
							end
							continue
						end
						table.insert(Frame.Stack, Array.Data[Index])
					elseif Instruction.Opcode.Mnemonic == "invokedynamic" then
						const Resolved, Throwable = Class:ResolveDynamic(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						if Resolved.Exception then
							if HandleException(Resolved.Exception, Frame.BCI) then
								return
							end
							continue
						end
						const CallSite = Resolved.Return :: JVMTypes.JavaVirtualMachineObject
						table.insert(
							Frame.Thread.Frames,
							Frame.Thread:CreateFrame(
								CallSite.Class:GetMethod("getTarget", "()Ljava/lang/invoke/MethodHandle;") or error("***"),
								{ [0] = CallSite }
							)
						)
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						const MethodHandle = Exec.Return :: JVMTypes.JavaVirtualMachineObject
						
						table.insert(
							Frame.Thread.Frames,
							Frame.Thread:CreateFrame(
								MethodHandle.Class:GetMethod("type", "()Ljava/lang/invoke/MethodType;") or error("***"),
								{ [0] = MethodHandle }
							)
						)
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						const MethodType = Exec.Return :: JVMTypes.JavaVirtualMachineObject
						table.insert(
							Frame.Thread.Frames,
							Frame.Thread:CreateFrame(
								MethodType.Class:GetMethod("parameterArray", "()[Ljava/lang/Class;") or error("***"),
								{ [0] = MethodType }
							)
						)
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						const Parameters = Exec.Return :: JVMTypes.JavaVirtualMachineArrayObjectTable
						const ParameterTypes: { JVMTypes.JavaVirtualMachineClass } = {}
						for _, ParameterTypeObject in Parameters.Data do
							table.insert(ParameterTypes, (ParameterTypeObject :: JVMTypes.JavaVirtualMachineClassObject).Represents)
						end
						const Popped = PopParameters(0, ParameterTypes) :: { JVMTypes.JavaVirtualMachineObject }
						const LK = Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Object", Class.DefiningLoader) or error("***")
						const Arguments = LK:CreateArray(Frame.Thread, Parameters.ElementCapacity) :: JVMTypes.JavaVirtualMachineArrayObjectTable
						Arguments.Data = Popped
						const Throwable = ExecInvokeVirtual(
							Frame.Thread,
							MethodHandle.Class:GetMethod("invokeExact", "([Ljava/lang/Object;)Ljava/lang/Object;") or error("***"),
							{ [0] = MethodHandle, [1] = Arguments }
						)
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						if Exec.Return then
							table.insert(Frame.Stack, Exec.Return)
						end
					elseif Instruction.Opcode.Mnemonic == "invokestatic" then
						local Resolved, Throwable
						if Class.File.ConstantPool[Instruction.Operands[1]].Tag == "CONSTANT_Methodref" then
							Resolved, Throwable = Class:ResolveMethodRef(Frame.Thread, Instruction.Operands[1])
						else
							Resolved, Throwable = Class:ResolveInterfaceMethodRef(Frame.Thread, Instruction.Operands[1])
						end
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						const Throwable = ExecInvokeStatic(Frame.Thread, Resolved, PopParameters(0, Resolved.Arguments))
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						const OK, Exec = pcall(Frame.Thread.Execute, Frame.Thread)
						if not OK then
							const Exec = (Exec :: any) :: string
							if string.sub(Exec, #Exec - 13) == "stack overflow" then
								error(" 64SOPROP_UP")
							elseif string.sub(Exec, #Exec - 6) == "PROP_UP" then
								const Number = tonumber(string.sub(Exec, #Exec - 10, #Exec - 9))
								const Status = string.sub(Exec, #Exec - 8, #Exec - 7)
								if not Number then
									error("Catastrophic failure")
								end
								if Number > 0 then
									error(` {Number - 1}{Status}PROP_UP`)
								elseif Status == "SO" then
									const StackOverflowErrorClass, Throwable = Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.StackOverflowError")
									if Throwable then
										Frame.Exception = Throwable
									end
									if not StackOverflowErrorClass then
										error("Impossible branch")
									end
									local StackOverflowError = StackOverflowErrorClass:NewObjectUninitialized()
									table.insert(
										Frame.Thread.Frames,
										Frame.Thread:CreateFrame(
											StackOverflowErrorClass:GetMethod("<init>", "()V") or error("***"),
											{ [0] = StackOverflowError }
										)
									)
									const Exec = Frame.Thread:Execute()
									if Exec.Exception then
										error("*")
									end
									Frame.Exception = StackOverflowError
									Frame.Status = "COMPLETE"
									return
								else
									error(Status)
								end
							end
							error(Exec)
						end
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						if Exec.Return then
							table.insert(Frame.Stack, Exec.Return)
						end
					elseif Instruction.Opcode.Mnemonic == "invokespecial" then
						local Resolved, Throwable
						if Class.File.ConstantPool[Instruction.Operands[1]].Tag == "CONSTANT_Methodref" then
							Resolved, Throwable = Class:ResolveMethodRef(Frame.Thread, Instruction.Operands[1])
						else
							Resolved, Throwable = Class:ResolveInterfaceMethodRef(Frame.Thread, Instruction.Operands[1])
						end
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						const Parameters = PopParameters(1, Resolved.Arguments)
						Parameters[0] = table.remove(Frame.Stack)
						if Parameters[0] == NULL then
							error("***") -- NullPointerException
						end
						local C: JVMTypes.JavaVirtualMachineClass
						if
							Resolved.File.Name.Value ~= "<init>" and
							(not Resolved.Class.File.AccessFlags["ACC_INTERFACE"] and
								Subclass(self.Class, Resolved.Class))
						then
							C = self.Class.Super :: JVMTypes.JavaVirtualMachineClass
						else
							C = Resolved.Class
						end
						local S123Method: JVMTypes.JavaVirtualMachineMethod? = nil
						local LookingIn: JVMTypes.JavaVirtualMachineClass? = C
						while LookingIn do
							S123Method = LookingIn:GetMethod(Resolved.File.Name.Value, Resolved.File.Descriptor.Value)
							if S123Method and not S123Method.File.AccessFlags["ACC_ABSTRACT"] then
								break
							end
							LookingIn = LookingIn.Super
						end
						if not S123Method then
							error("***")
						end
						if S123Method.File.AccessFlags["ACC_ABSTRACT"] then
							error("***") -- AbstractMethodError
						end
						table.insert(Frame.Thread.Frames, Frame.Thread:CreateFrame(S123Method, Parameters))
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						if Exec.Return then
							table.insert(Frame.Stack, Exec.Return)
						end
					elseif Instruction.Opcode.Mnemonic == "invokevirtual" then
						const Resolved, Throwable = Class:ResolveMethodRef(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						const Parameters = PopParameters(1, Resolved.Arguments)
						Parameters[0] = table.remove(Frame.Stack)
						const Throwable = ExecInvokeVirtual(Frame.Thread, Resolved, Parameters)
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						if Exec.Return then
							table.insert(Frame.Stack, Exec.Return)
						end
					elseif Instruction.Opcode.Mnemonic == "invokeinterface" then
						const Resolved, Throwable = Class:ResolveInterfaceMethodRef(Frame.Thread, Instruction.Operands[1])
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not Resolved then
							error("Impossible branch")
						end
						const Parameters = PopParameters(1, Resolved.Arguments)
						Parameters[0] = table.remove(Frame.Stack)
						if Parameters[0] == NULL then
							const NullPointerExceptionClass, Throwable = Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.NullPointerException", Class.DefiningLoader)
							if Throwable then
								if HandleException(Throwable, Frame.BCI) then
									return
								end
								continue
							end
							if not NullPointerExceptionClass then
								error("Impossible branch")
							end
							const NullPointerException = NullPointerExceptionClass:NewObjectUninitialized()
							table.insert(
								Frame.Thread.Frames,
								Frame.Thread:CreateFrame(
									NullPointerExceptionClass:GetMethod("<init>", "()V") or error("***"),
									{ [0] = NullPointerException }
								)
							)
							const Exec = Frame.Thread:Execute()
							if Exec.Exception then
								if HandleException(Exec.Exception, Frame.BCI) then
									return
								end
								continue
							end
							if HandleException(NullPointerException, Frame.BCI) then
								return
							end
							continue
						end
						const Selected = MethodSelection((Parameters[0] :: JVMTypes.JavaVirtualMachineObject).Class, Resolved)
						table.insert(
							Frame.Thread.Frames,
							Frame.Thread:CreateFrame(Selected, Parameters)
						)
						const Exec = Frame.Thread:Execute()
						if Exec.Exception then
							if HandleException(Exec.Exception, Frame.BCI) then
								return
							end
							continue
						end
						if Exec.Return then
							table.insert(Frame.Stack, Exec.Return)
						end
					elseif Instruction.Opcode.Mnemonic == "swap" then
						const V1 = table.remove(Frame.Stack) :: JVMTypes.MethodTypes
						const V2 = table.remove(Frame.Stack) :: JVMTypes.MethodTypes
						table.insert(Frame.Stack, V1)
						table.insert(Frame.Stack, V2)
					elseif Instruction.Opcode.Mnemonic == "pop" then
						table.remove(Frame.Stack)
					elseif Instruction.Opcode.Mnemonic == "dup" then
						table.insert(Frame.Stack, Frame.Stack[#Frame.Stack])
					elseif Instruction.Opcode.Mnemonic == "dup_x1" then
						const V1 = table.remove(Frame.Stack) :: JVMTypes.MethodTypes
						const V2 = table.remove(Frame.Stack) :: JVMTypes.MethodTypes
						table.insert(Frame.Stack, V1)
						table.insert(Frame.Stack, V2)
						table.insert(Frame.Stack, V1)
					elseif Instruction.Opcode.Mnemonic == "new" then
						const CreatingClass, Throwable = Class:ResolveClass(Frame.Thread, Instruction.Operands[1], true)
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not CreatingClass then
							error("Impossible branch")
						end
						const ThrowableClass, Throwable = Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Throwable", Class.DefiningLoader)
						if Throwable then
							if HandleException(Throwable, Frame.BCI) then
								return
							end
							continue
						end
						if not ThrowableClass then
							error("Impossible branch")
						end
						const New = CreatingClass:NewObjectUninitialized()
						if Subclass(CreatingClass, ThrowableClass) or CreatingClass == ThrowableClass then
							const Throwable = FillExceptionStackTrace(Frame.Thread, New)
							if Throwable then
								if HandleException(Throwable, Frame.BCI) then
									return
								end
								continue
							end
						end
						table.insert(Frame.Stack, New)
					elseif Instruction.Opcode.Mnemonic == "newarray" then
						const Type = Instruction.Operands[1]
						const Count = table.remove(Frame.Stack) :: number
						const Class = if Type == T_BOOLEAN then Class.JavaVirtualMachine.PrimitiveBOOLEAN
							elseif Type == T_BYTE then Class.JavaVirtualMachine.PrimitiveBYTE
							elseif Type == T_CHAR then Class.JavaVirtualMachine.PrimitiveCHAR
							elseif Type == T_SHORT then Class.JavaVirtualMachine.PrimitiveSHORT
							elseif Type == T_INT then Class.JavaVirtualMachine.PrimitiveINT
							elseif Type == T_LONG then Class.JavaVirtualMachine.PrimitiveLONG
							elseif Type == T_DOUBLE then Class.JavaVirtualMachine.PrimitiveDOUBLE
							else error("***")
						table.insert(Frame.Stack, Class:CreateArray(Frame.Thread, Count))
					elseif Instruction.Opcode.Mnemonic == "anewarray" then
						const Type, Throwable = Class:ResolveClass(Frame.Thread, Instruction.Operands[1], false)
						if Throwable then
							Frame.Exception = Throwable
							warn("EXCEPTIONS!")
							error("*")
						end
						if not Type then
							error("Impossible branch")
						end
						const Count = table.remove(Frame.Stack) :: number
						table.insert(Frame.Stack, Type:CreateArray(Frame.Thread, Count))
					elseif
						Instruction.Opcode.Mnemonic == "ireturn" or
						Instruction.Opcode.Mnemonic == "areturn" or
						Instruction.Opcode.Mnemonic == "dreturn"
					then
						Frame.Status = "COMPLETE"
						Frame.Return = table.remove(Frame.Stack)
						return
					elseif Instruction.Opcode.Mnemonic == "athrow" then
						const ExceptionObject = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						if ExceptionObject == NULL then
							error("***") -- NullPointerException
						end
						if HandleException(ExceptionObject, Frame.BCI) then
							return
						end
						continue
					elseif Instruction.Opcode.Mnemonic == "instanceof" then
						const Check = Frame.Stack[#Frame.Stack] :: JVMTypes.JavaVirtualMachineObject
						if Check == NULL then
							table.insert(Frame.Stack, 0)
						else
							const Against, Throwable = Class:ResolveClass(Frame.Thread, Instruction.Operands[1], false)
							if Throwable then
								error("**")
							end
							if not Against then
								error("Impossible branch")
							end
							table.insert(Frame.Stack, if RepresentationOf(Check.Class, Against) then 1 else 0)
						end
					elseif Instruction.Opcode.Mnemonic == "checkcast" then
						const Check = Frame.Stack[#Frame.Stack] :: JVMTypes.JavaVirtualMachineObject
						if Check ~= NULL then
							const Against, Throwable = Class:ResolveClass(Frame.Thread, Instruction.Operands[1], false)
							if Throwable then
								error("**")
							end
							if not Against then
								error("Impossible branch")
							end
							if not RepresentationOf(Check.Class, Against) then
								const ClassCastExceptionClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Thread, "java.lang.ClassCastException")
								if Throwable then
									if HandleException(Throwable, Frame.BCI) then
										return
									end
									continue
								end
								if not ClassCastExceptionClass then
									error("Impossible branch")
								end
								const ClassCastException = ClassCastExceptionClass:NewObjectUninitialized()
								table.insert(
									Frame.Thread.Frames,
									Frame.Thread:CreateFrame(
										ClassCastExceptionClass:GetMethod("<init>", "()V") or error("***"),
										{ [0] = ClassCastException }
									)
								)
								const Exec = Frame.Thread:Execute()
								if Exec.Exception then
									if HandleException(Exec.Exception, Frame.BCI) then
										return
									end
									continue
								end
								if HandleException(ClassCastException, Frame.BCI) then
									return
								end
								continue
							end
						end
					elseif Instruction.Opcode.Mnemonic == "return" then
						Frame.Status = "COMPLETE"
						return
					elseif Instruction.Opcode.Mnemonic == "nop" then
					elseif Instruction.Opcode.Mnemonic == "lookupswitch" then
						const Key = table.remove(Frame.Stack) :: number
						local Adjusted = false
						for I = 2, #Instruction.Operands, 2 do
							if Key == Instruction.Operands[I] then
								Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[I + 1]]
								Adjusted = true
								break
							end
						end
						if Adjusted then
							continue
						end
						Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
						continue
					elseif Instruction.Opcode.Mnemonic == "tableswitch" then
						const TSIndex = table.remove(Frame.Stack) :: number
						if TSIndex < Instruction.Operands[2] or TSIndex > Instruction.Operands[3] then
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[1]]
							continue
						else
							Index = Frame.BCIToIndex[Frame.BCI + Instruction.Operands[4 + (TSIndex - Instruction.Operands[2])]]
							continue
						end
					elseif Instruction.Opcode.Mnemonic == "monitorenter" then
						const Object = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						if Object == NULL then
							error("***")
						end
						if Object.EntryCount > 0 and Object.MonitoringThread ~= Frame.Thread then
							error("**")
						else
							Object.MonitoringThread = Frame.Thread
							Object.EntryCount += 1
						end
					elseif Instruction.Opcode.Mnemonic == "monitorexit" then
						const Object = table.remove(Frame.Stack) :: JVMTypes.JavaVirtualMachineObject
						if Object == NULL then
							error("***")
						end
						if Object.EntryCount > 0 and Object.MonitoringThread == Frame.Thread then
							Object.EntryCount -= 1
						else
							error("**") -- IllegalMonitorStateException
						end
					else
						error(Instruction.Opcode.Mnemonic)
					end
					Index += 1
				end
				error("***")
			end
			Execute = JVMExecute :: (self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame) -> ()
		end
		const ArgumentsClasses, Throwable = DescriptorToClasses(Thread, Class, Method.Descriptor.Value)
		if Throwable then
			return nil, Throwable
		end
		assert(ArgumentsClasses)
		Class.Methods[I] = {
			File = Method,
			Class = Class,
			Arguments = ArgumentsClasses,
			Return = table.remove(ArgumentsClasses) :: JVMTypes.JavaVirtualMachineClass,
			SignaturePolymorphic = ((Class.File.ThisClass.Name.Value == "java/lang/invoke/MethodHandle" or
				Class.File.ThisClass.Name.Value == "java/lang/invoke/VarHandle") and
				string.sub(Method.Name.Value, 1, 21) == "([Ljava/lang/Object;)" and
				Method.AccessFlags.ACC_VARARGS and Method.AccessFlags.ACC_NATIVE) :: boolean,
			Execute = Execute
		}
	end
	Class.DefiningLoader = Loader
	Class.Status = "PREPARED"
	
	if
		Thread and
		Thread.Suspended > -1 and
		self.Debugging and
		self.Debugging.Monitor.CLASS_PREPARE
	then
		for Monitor, _ in self.Debugging.Monitor.CLASS_PREPARE :: { [JVMTypes.EventMonitor]: boolean } do
			local Skip = false
			for _, Modifier in Monitor.Modifiers do
				if Modifier.Kind == "ClassMatch" then
					const Modifier = Modifier :: JVMTypes.EventModifierClassMatch
					const Name = ClassFileNameToBinaryName(Class.File.ThisClass.Name.Value)
					if string.sub(Modifier.ClassPattern, 1, 1) == '*' then
						const EndWith = string.sub(Modifier.ClassPattern, 2)
						if string.sub(Name, #Name - #EndWith) ~= EndWith then
							Skip = true
							break
						end
					elseif string.sub(Modifier.ClassPattern, #Modifier.ClassPattern) == '*' then
						const StartWith = string.sub(Modifier.ClassPattern, 1, #Modifier.ClassPattern - 1)
						if string.sub(Name, 1, #StartWith) ~= StartWith then
							Skip = true
							break
						end
					elseif Name ~= Modifier.ClassPattern then
						Skip = true
						break
					end
				else
					error(Modifier.Kind)
				end
			end
			if Skip then
				continue
			end

			assert(Thread)
			const ID = self.Debugging.IDs.Requests.Values[Monitor]
			const Data = BufferWriter(27)
			Data.Endian = "BIG"
			if Monitor.SuspendPolicy == "ALL" then
				Data:WriteFixed("I8", 2)
				for Thread, _ in self.Threads do
					Thread.Suspended += 1
				end
			elseif Monitor.SuspendPolicy == "EVENT_THREAD" then
				Data:WriteFixed("I8", 1)
				Thread.Suspended += 1
			else
				Data:WriteFixed("I8", 0)
			end
			Data:WriteFixed("I32", 1)
			Data:WriteFixed("I8", JDWP_EventKind_CLASS_PREPARE)
			Data:WriteFixed("I32", ID)
			Data:WriteFixed("I32", InsertIntoReclaimable(self.Debugging.IDs.Objects, Thread.BackingThread))
			Data:WriteFixed("I8", JDWPTypeTag(Class))
			Data:WriteFixed("I32", InsertIntoReclaimable(self.Debugging.IDs.ReferenceTypes, Class))
			const Signature = JDWPSignature(Class)
			Data:WriteFixed("I32", #Signature); Data:WriteString(Signature)
			Data:WriteFixed("I32", JDWPStatus(Class))
			const CompositeID = math.random(0, 2^31 - 1)
			--warn(CompositeID)
			self.Debugging.Server:SendCommand(CompositeID, 0, 64, 100, Data:AsBuffer())
		end
		if Thread and Thread.Suspended > 0 then
			warn("CF Y", Class.File.ThisClass.Name.Value)
			coroutine.yield()
		end
	end
	
	return Class, nil
end

const function JVMDeriveClass(
	self: JVMTypes.JavaVirtualMachine,
	Thread: JVMTypes.JavaVirtualMachineThread?,
	Name: string,
	Loader: JVMTypes.JavaVirtualMachineObject?
): (JVMTypes.JavaVirtualMachineClass?, JVMTypes.JavaVirtualMachineObject?)
	const Index: JVMTypes.JavaVirtualMachineObject | "BOOTSTRAP" = if Loader then Loader else "BOOTSTRAP"
	local InitiatedLoads = self.MethodArea.ClassLoaders[Index]
	if InitiatedLoads then
		const LoadedClass = InitiatedLoads[Name]
		if LoadedClass then
			if LoadedClass.Status == "DERIVATION" then
				error("***") -- ClassCircularityError
			else
				error("***") -- LinkageError
			end
		end
	end
	local ClassFile: Types.ClassFile | ClassDecoder.DecodingError
	if Loader then
		error("***")
	elseif string.sub(Name, 1, 1) == '[' then
		local Dimensions, Offset = 1, 2
		while string.sub(Name, Offset, Offset) == '[' do
			Dimensions += 1
			Offset += 1
		end
		const ComponentName = string.sub(Name, Offset)
		local Component: JVMTypes.JavaVirtualMachineClass
		if ComponentName == "B" then
			Component = self.PrimitiveBYTE
		elseif ComponentName == "C" then
			Component = self.PrimitiveCHAR
		elseif ComponentName == "D" then
			Component = self.PrimitiveDOUBLE
		elseif ComponentName == "J" then
			Component = self.PrimitiveLONG
		elseif ComponentName == "F" then
			Component = self.PrimitiveFLOAT
		elseif ComponentName == "I" then
			Component = self.PrimitiveINT
		elseif ComponentName == "S" then
			Component = self.PrimitiveSHORT
		elseif ComponentName == "Z" then
			Component = self.PrimitiveBOOLEAN
		else
			const LoadedComponent, Throwable = self:GetClass(Thread, string.sub(ComponentName, 2, #ComponentName - 1), Loader)
			if Throwable then
				return nil, Throwable
			end
			if not LoadedComponent then
				error("Impossible branch")
			end
			Component = LoadedComponent	
		end
		return CreateArrayClass(Thread or error("Catastrophic failure"), Component), nil
	else
		const Downloaded = self.BootstrapClassFileSource(Name)
		if not Downloaded then
			if not Thread then
				error(`Catastrophic failure: Couldn't download {Name}`)
			end

			const ClassNotFoundExceptionClass, Throwable = self:GetClass(Thread, "java.lang.ClassNotFoundException")
			if Throwable then
				return nil, Throwable
			end
			if not ClassNotFoundExceptionClass then
				error("Impossible branch")
			end
			const ClassNotFoundException = ClassNotFoundExceptionClass:NewObjectUninitialized()
			const Message, Throwable = self:CreateString(Thread, `No representation of {Name} was found with the bootstrap class loader`)
			if Throwable then
				return nil, Throwable
			end
			assert(Message)
			table.insert(
				Thread.Frames,
				Thread:CreateFrame(
					ClassNotFoundExceptionClass:GetMethod("<init>", "(Ljava/lang/String;)V") or error("***"),
					{ [0] = ClassNotFoundException, [1] = Message }
				)
			)
			const Exec = Thread:Execute()
			if Exec.Exception then
				warn("TODO: SUPPRESSION")
				return nil, Exec.Exception
			end
			const FEThrowable = FillExceptionStackTrace(Thread, ClassNotFoundException)
			if FEThrowable then
				warn("TODO: SUPPRESSION")
				return nil, FEThrowable
			end
			return nil, ClassNotFoundException
		end
		ClassFile = Downloaded
	end
	if ClassFile.SubjectKind == "ClassFileError" then
		error("***") -- ClassFormatError, UnsupportedClassVersionError
	end
	const ClassFile = ClassFile :: Types.ClassFile
	if ClassFile.ThisClass.Name.Value ~= string.gsub(Name, "%.", "/") or ClassFile.AccessFlags["ACC_MODULE"] then
		print(ClassFile.ThisClass.Name.Value)
		error("***") -- NoClassDefFoundError
	end
	const Class: JVMTypes.JavaVirtualMachineClass = self:SkeletonClass(ClassFile :: Types.ClassFile)
	if not InitiatedLoads then
		InitiatedLoads = {}
		self.MethodArea.ClassLoaders[Index] = InitiatedLoads
	end
	InitiatedLoads[Name] = Class
	return self:DeriveClassSkeleton(Thread, Class, Loader)
end

const function JVMGetClass(
	self: JVMTypes.JavaVirtualMachine,
	Thread: JVMTypes.JavaVirtualMachineThread?,
	Name: string,
	Loader: JVMTypes.JavaVirtualMachineObject?
): (JVMTypes.JavaVirtualMachineClass?, JVMTypes.JavaVirtualMachineObject?)
	const Name = string.gsub(Name, "/", ".")
	const Index: JVMTypes.JavaVirtualMachineObject | "BOOTSTRAP" = if Loader then Loader else "BOOTSTRAP"
	const InitiatedLoads = self.MethodArea.ClassLoaders[Index]
	local LoadedClass: JVMTypes.JavaVirtualMachineClass
	if InitiatedLoads then
		const AlreadyLoaded = InitiatedLoads[Name]
		if AlreadyLoaded then
			return AlreadyLoaded, nil
		end
	end
	const Loaded, Throwable = self:DeriveClass(Thread, Name, Loader)
	if Throwable then
		return nil, Throwable
	end
	return Loaded, nil
end

const function HandleThreadEdgeException(
	Thread: JVMTypes.JavaVirtualMachineThread,
	Throwable: JVMTypes.JavaVirtualMachineObject
)
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			Thread.BackingThread.Class:GetMethod(
				"getUncaughtExceptionHandler",
				"()Ljava/lang/Thread$UncaughtExceptionHandler;"
			) or error("***"),
			{ [0] = Thread.BackingThread }
		)
	)
	local UEHFrame = Thread:Execute()
	if UEHFrame.Return ~= NULL then
		error("***")
	end
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			Thread.BackingThread.Class:GetMethod(
				"getThreadGroup",
				"()Ljava/lang/ThreadGroup;"
			) or error("***"),
			{ [0] = Thread.BackingThread }
		)
	)
	local TGFrame = Thread:Execute()
	if TGFrame.Return ~= NULL then
		const ThreadGroup = TGFrame.Return :: JVMTypes.JavaVirtualMachineObject
		table.insert(
			Thread.Frames,
			Thread:CreateFrame(
				ThreadGroup.Class:GetMethod(
					"uncaughtException",
					"(Ljava/lang/Thread;Ljava/lang/Throwable;)V"
				) or error("***"),
				{ [0] = ThreadGroup, [1] = Thread.BackingThread, [2] = Throwable }
			)
		)
		Thread:Execute()
		return
	end
	error("***")
end

const function ThreadExecute(self: JVMTypes.JavaVirtualMachineThread): JVMTypes.JavaVirtualMachineThreadFrame
	const LocalFrame = self.Frames[#self.Frames]
	if not LocalFrame then
		error("***")
	end
	if LocalFrame.Kind == "JVM" then
		(LocalFrame :: JVMTypes.JavaVirtualMachineThreadFrameJVM).Status = "IN PROGRESS"
	end
	if self.Suspended > 0 then
		coroutine.yield()
	end
	LocalFrame.Method:Execute(LocalFrame)
	if LocalFrame.Kind == "JVM" then
		const LocalFrame = LocalFrame :: JVMTypes.JavaVirtualMachineThreadFrameJVM
		if LocalFrame.Status == "COMPLETE" then
			self.Frames[#self.Frames] = nil
		end
	elseif LocalFrame.Kind == "NATIVE" then
		self.Frames[#self.Frames] = nil
	end
	return LocalFrame
end

const function JVMCreateThreadInternal(
	self: JVMTypes.JavaVirtualMachine,
	Name: string?
): JVMTypes.JavaVirtualMachineThread
	const NewThread: JVMTypes.JavaVirtualMachineThread = {
		JavaVirtualMachine = self,
		BackingThread = nil :: any,
		BackingRoutine = nil :: any,
		Frames = {},
		CreateFrame = ThreadCreateFrame,
		Execute = ThreadExecute,

		Suspended = 0
	}
	
	const ThreadClass, Throwable = self:GetClass(NewThread, "java.lang.Thread")
	if not ThreadClass then
		error(`Catastrophic failure {Throwable}`)
	end
	const NewThreadObject = ThreadClass:NewObjectUninitialized()
	NewThread.BackingThread = NewThreadObject :: JVMTypes.JavaVirtualMachineThreadObject
	NewThread.BackingThread.Thread = NewThread
	self:InitializeClass(NewThread, ThreadClass)
	
	const ThreadGroupClass, Throwable = self:GetClass(NewThread, "java.lang.ThreadGroup")
	if not ThreadGroupClass then
		error(`Catastrophic failure {Throwable}`)
	end
	self:InitializeClass(NewThread, ThreadGroupClass)
	const ThreadUtilsClass, Throwable = self:GetClass(NewThread, "jdk.internal.ThreadUtils")
	if not ThreadUtilsClass then
		error(`Catastrophic failure {Throwable}`)
	end
	self:InitializeClass(NewThread, ThreadUtilsClass)
	const ITG = ThreadUtilsClass:GetField("initialThreadGroup", "Ljava/lang/ThreadGroup;") or error("***")
	if self.Debugging then
		table.insert(self.Debugging.ParentlessThreadGroups, ITG.Value)
	end
	const String, Throwable = self:CreateString(NewThread, Name or "main")
	if not String then
		error(`Catastrophic failure {Throwable}`)
	end
	table.insert(
		NewThread.Frames,
		NewThread:CreateFrame(
			ThreadClass:GetMethod("<init>", "(Ljava/lang/ThreadGroup;Ljava/lang/String;)V") or error("***"),
			{ [0] = NewThreadObject, [1] = ITG.Value :: JVMTypes.JavaVirtualMachineObject, [2] = String }
		)
	)
	const Result = NewThread:Execute() :: JVMTypes.JavaVirtualMachineThreadFrameJVM
	if Result.Exception then
		error("***")
	end
	
	if self.Debugging then
		const function LocalThreadExecuteDebug()
			if NewThread.Suspended > -1 and self.Debugging.Monitor.THREAD_START then
				for Monitor, _ in self.Debugging.Monitor.THREAD_START :: { [JVMTypes.EventMonitor]: boolean } do
					for _, Modifier in Monitor.Modifiers do
						if Modifier.Kind == "PlatformThreadsOnly" then

						else
							error(Modifier.Kind)
						end
					end


					const ID = self.Debugging.IDs.Requests.Values[Monitor]
					const Data = BufferWriter(14)
					Data.Endian = "BIG"
					if Monitor.SuspendPolicy == "ALL" then
						Data:WriteFixed("I8", 2)
						NewThread.Suspended += 1
						for Thread, _ in self.Threads do
							Thread.Suspended += 1
						end
					elseif Monitor.SuspendPolicy == "EVENT_THREAD" then
						Data:WriteFixed("I8", 1)
						NewThread.Suspended += 1
					else
						Data:WriteFixed("I8", 0)
					end
					Data:WriteFixed("I32", 1)
					Data:WriteFixed("I8", JDWP_EventKind_THREAD_START)
					Data:WriteFixed("I32", ID)
					Data:WriteFixed("I32", InsertIntoReclaimable(self.Debugging.IDs.Objects, NewThread.BackingThread))
					const CompositeID = math.random(0, 2^31 - 1)
					--warn(CompositeID)
					self.Debugging.Server:SendCommand(CompositeID, 0, 64, 100, Data:AsBuffer())
				end
			end
			const Exec = NewThread:Execute()
			if  NewThread.Suspended > -1 and self.Debugging.Monitor.THREAD_DEATH then
				for Monitor, _ in self.Debugging.Monitor.THREAD_DEATH :: { [JVMTypes.EventMonitor]: boolean } do
					for _, Modifier in Monitor.Modifiers do
						if Modifier.Kind == "PlatformThreadsOnly" then

						else
							error(Modifier.Kind)
						end
					end
					const ID = self.Debugging.IDs.Requests.Values[Monitor]
					const Data = BufferWriter(14)
					Data.Endian = "BIG"
					if Monitor.SuspendPolicy == "ALL" then
						Data:WriteFixed("I8", 2)
						NewThread.Suspended += 1
						for Thread, _ in self.Threads do
							Thread.Suspended += 1
						end
					elseif Monitor.SuspendPolicy == "EVENT_THREAD" then
						Data:WriteFixed("I8", 1)
						NewThread.Suspended += 1
					else
						Data:WriteFixed("I8", 0)
					end
					Data:WriteFixed("I32", 1)
					Data:WriteFixed("I8", JDWP_EventKind_THREAD_DEATH)
					Data:WriteFixed("I32", ID)
					Data:WriteFixed("I32", InsertIntoReclaimable(self.Debugging.IDs.Objects, NewThread.BackingThread))
					const CompositeID = math.random(0, 2^31 - 1)
					--warn(CompositeID)
					self.Debugging.Server:SendCommand(CompositeID, 0, 64, 100, Data:AsBuffer())
				end
			end
			if Exec.Exception then
				HandleThreadEdgeException(NewThread, Exec.Exception)
			end
			self.Threads[NewThread] = nil
		end
		NewThread.BackingRoutine = coroutine.create(LocalThreadExecuteDebug)
	else
		const function LocalThreadExecute()
			const Exec = NewThread:Execute()
			if Exec.Exception then
				HandleThreadEdgeException(NewThread, Exec.Exception)
			end
			self.Threads[NewThread] = nil
		end
		NewThread.BackingRoutine = coroutine.create(LocalThreadExecute)
	end
	
	return NewThread
end

const function JVMGetClassObject(self: JVMTypes.JavaVirtualMachine, Thread: JVMTypes.JavaVirtualMachineThread, Class: JVMTypes.JavaVirtualMachineClass): (JVMTypes.JavaVirtualMachineClassObject?, JVMTypes.JavaVirtualMachineObject?)
	const ClassObject = self.MethodArea.ClassObjects[Class]
	if ClassObject then
		return ClassObject, nil
	end

	const ClassClass, Throwable = Class.JavaVirtualMachine:GetClass(Thread, "java.lang.Class")
	if Throwable then
		return nil, Throwable
	end
	if not ClassClass then
		error("Impossible branch")
	end
	const NewClass = ClassClass:NewObjectUninitialized() :: JVMTypes.JavaVirtualMachineClassObject
	table.insert(
		Thread.Frames,
		Thread:CreateFrame(
			ClassClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewClass }
		)
	)
	const Exec = Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	self.MethodArea.ClassObjects[Class] = NewClass
	NewClass.Represents = Class
	return NewClass, nil
end

const function WriteJDWPString(
	Writer: BufferWriter.BufferWriter,
	String: string
)
	Writer:WriteFixed("I32", #String)
	Writer:WriteString(String)
end

const function WriteJDWPLocation(
	self: JVMTypes.JavaVirtualMachineDebugging,
	Writer: BufferWriter.BufferWriter,
	Class: JVMTypes.JavaVirtualMachineClass,
	Method: JVMTypes.JavaVirtualMachineMethod,
	Index: number
)
	Writer:WriteFixed("I8", JDWPTypeTag(Class))
	Writer:WriteFixed("I32", InsertIntoReclaimable(self.IDs.ReferenceTypes, Class))
	Writer:WriteFixed("I32", InsertIntoReclaimable(self.IDs.Methods, Method))
	Writer:WriteFixed("I32", 0)
	Writer:WriteFixed("I32", Index) -- TODO LONG
end

const function CreateJavaVirtualMachine(
	ClassFileSource: (Name: string) -> Types.ClassFile,
	Debugger: JVMDebug.DebugServer?
): JVMTypes.JavaVirtualMachine
	const PreJVM = {
		BootstrapClassFileSource = ClassFileSource,
		CreateThread = JVMCreateThreadInternal,
		GetClass = JVMGetClass,
		SkeletonClass = JVMSkeletonClass,
		DeriveClass = JVMDeriveClass,
		DeriveClassSkeleton = JVMDeriveClassSkeleton,
		InitializeClass = JVMInitializeClass,
		GetClassObject = JVMGetClassObject,
		CreateString = JVMCreateString,
		MethodArea = {
			ClassLoaders = {},
			ClassObjects = {}
		},

		Threads = {}
	} :: JVMTypes.JavaVirtualMachine
	const function CreatePrimitive(Name: string): JVMTypes.JavaVirtualMachineClass
		const File: Types.ClassFile = {
			SubjectKind = "ClassFile",
			Version = 0,
			ConstantPool = {},
			AccessFlags = { ACC_PUBLIC = 0x0001, ACC_FINAL = 0x0010, ACC_ABSTRACT = 0x0400 },
			ThisClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = Name } },
			SuperClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = "java/lang/Object" } } :: Types.ConstantPoolClassInfo,
			Interfaces = {},
			Fields = {},
			Methods = {},
			Attributes = {}
		}
		const Skeleton = JVMSkeletonClass(PreJVM, File)
		Skeleton.Type = "PRIMITIVE"
		return Skeleton
	end
	PreJVM.PrimitiveBOOLEAN = CreatePrimitive("boolean")
	PreJVM.PrimitiveBYTE = CreatePrimitive("byte")
	PreJVM.PrimitiveSHORT = CreatePrimitive("short")
	PreJVM.PrimitiveCHAR = CreatePrimitive("char")
	PreJVM.PrimitiveINT = CreatePrimitive("int")
	PreJVM.PrimitiveFLOAT = CreatePrimitive("float")
	PreJVM.PrimitiveLONG = CreatePrimitive("long")
	PreJVM.PrimitiveDOUBLE = CreatePrimitive("double")
	PreJVM.PrimitiveVOID = CreatePrimitive("void")

	if Debugger then
		const DebuggerExecutive = JVMCreateThreadInternal(PreJVM, "JDWPExecutive")
		DebuggerExecutive.Suspended = -1

		const function GetReferenceTypeByID(ID: number): (JVMTypes.JavaVirtualMachineClass?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_CLASS
			end
			assert(PreJVM.Debugging)
			const ReferenceTypeCandidate = PreJVM.Debugging.IDs.ReferenceTypes.Indices[ID]
			if not ReferenceTypeCandidate then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			return ReferenceTypeCandidate, nil
		end

		const function GetFrameByID(ID: number): (JVMTypes.JavaVirtualMachineThreadFrame?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_FRAMEID
			end
			assert(PreJVM.Debugging)
			const FrameCandidate = PreJVM.Debugging.IDs.Frames.Indices[ID]
			if not FrameCandidate then
				return nil, JDWP_Error_INVALID_FRAMEID
			end
			return FrameCandidate, nil
		end

		const function GetMethodByID(ID: number): (JVMTypes.JavaVirtualMachineMethod?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_METHODID
			end
			assert(PreJVM.Debugging)
			const MethodCandidate = PreJVM.Debugging.IDs.Methods.Indices[ID]
			if not MethodCandidate then
				return nil, JDWP_Error_INVALID_METHODID
			end
			return MethodCandidate, nil
		end

		const function GetFieldByID(ID: number): (Types.FieldInfo?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_FIELDID
			end
			assert(PreJVM.Debugging)
			const FieldCandidate = PreJVM.Debugging.IDs.Fields.Indices[ID]
			if not FieldCandidate then
				return nil, JDWP_Error_INVALID_FIELDID
			end
			return FieldCandidate, nil
		end

		const function GetThreadByID(ID: number): (JVMTypes.JavaVirtualMachineThreadObject?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_THREAD
			end
			assert(PreJVM.Debugging)
			const ThreadCandidate = PreJVM.Debugging.IDs.Objects.Indices[ID]
			if not ThreadCandidate then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			const ThreadClass, Throwable = PreJVM:GetClass(DebuggerExecutive, "java.lang.Thread")
			if Throwable then
				return nil, JDWP_Error_INTERNAL
			end
			assert(ThreadClass)
			if ThreadCandidate.Class ~= ThreadClass and (not Subclass(ThreadCandidate.Class, ThreadClass)) then
				return nil, JDWP_Error_INVALID_THREAD
			end
			return ThreadCandidate :: JVMTypes.JavaVirtualMachineThreadObject, nil
		end

		const function GetClassObjectByID(ID: number): (JVMTypes.JavaVirtualMachineClassObject?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			assert(PreJVM.Debugging)
			const ClassObjectCandidate = PreJVM.Debugging.IDs.Objects.Indices[ID]
			if not ClassObjectCandidate then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			const ClassClass, Throwable = PreJVM:GetClass(DebuggerExecutive, "java.lang.Class")
			if Throwable then
				return nil, JDWP_Error_INTERNAL
			end
			assert(ClassClass)
			if ClassObjectCandidate.Class ~= ClassClass and (not Subclass(ClassObjectCandidate.Class, ClassClass)) then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			return ClassObjectCandidate :: JVMTypes.JavaVirtualMachineClassObject, nil
		end

		const function GetStringByID(ID: number): (JVMTypes.JavaVirtualMachineObject?, number?)
			if ID == 0 then
				return nil, JDWP_Error_INVALID_THREAD
			end
			assert(PreJVM.Debugging)
			const StringCandidate = PreJVM.Debugging.IDs.Objects.Indices[ID]
			if not StringCandidate then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			const StringClass, Throwable = PreJVM:GetClass(DebuggerExecutive, "java.lang.String")
			if Throwable then
				return nil, JDWP_Error_INTERNAL
			end
			assert(StringClass)
			if StringCandidate.Class ~= StringClass and (not Subclass(StringCandidate.Class, StringClass)) then
				return nil, JDWP_Error_INVALID_STRING
			end
			return StringCandidate, nil
		end

		const function GetObjectByID(ID: number): (JVMTypes.JavaVirtualMachineObject?, number?)
			if ID == 0 then
				return NULL, nil
			end
			assert(PreJVM.Debugging)
			const ObjectCandidate = PreJVM.Debugging.IDs.Objects.Indices[ID]
			if not ObjectCandidate then
				return nil, JDWP_Error_INVALID_OBJECT
			end
			return ObjectCandidate, nil
		end

		const function GetArrayByID(ID: number): (JVMTypes.JavaVirtualMachineArrayObject?, number?)
			const Object, Error = GetObjectByID(ID)
			if Error then
				return nil, Error
			end
			assert(Object)
			if Object.Class.Type ~= "ARRAY" then
				return nil, JDWP_Error_INVALID_ARRAY
			end
			return Object :: JVMTypes.JavaVirtualMachineArrayObject, nil
		end
		
		const function DecodeValue(Reader: BufferReader.BufferReader): (any?, number?)
			const Tag = Reader:ReadFixed("I8")
			if Tag == JDWP_Tag_STRING then
				return GetStringByID(Reader:ReadFixed("I32"))
			elseif Tag == JDWP_Tag_OBJECT then
				return GetObjectByID(Reader:ReadFixed("I32"))
			elseif Tag == JDWP_Tag_CHAR then
				return Reader:ReadFixed("U16"), nil
			elseif Tag == JDWP_Tag_INT then
				return Reader:ReadFixed("I32"), nil
			elseif Tag == JDWP_Tag_DOUBLE then
				return Reader:ReadFixed("F64"), nil
			elseif Tag == JDWP_Tag_VOID then
				return nil, nil
			end
			error(Tag)
		end
		
		const function WriteValue(Writer: BufferWriter.BufferWriter, Descriptor: string, Value: JVMTypes.MethodTypes?)
			if Descriptor == "V" then
				Writer:WriteFixed("I8", JDWP_Tag_VOID)
				return
			end
			assert(PreJVM.Debugging)
			assert(Value)
			if Descriptor == "Ljava/lang/Class;" then
				Writer:WriteFixed("I8", JDWP_Tag_CLASS_OBJECT)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineClassObject)
				)
			elseif Descriptor == "Ljava/lang/ClassLoader;" then
				Writer:WriteFixed("I8", JDWP_Tag_CLASS_LOADER)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineObject)
				)
			elseif Descriptor == "Ljava/lang/String;" then
				Writer:WriteFixed("I8", JDWP_Tag_STRING)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineObject)
				)
			elseif Descriptor == "Ljava/lang/Thread;" then
				Writer:WriteFixed("I8", JDWP_Tag_THREAD)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineObject)
				)
			elseif Descriptor == "Ljava/lang/ThreadGroup;" then
				Writer:WriteFixed("I8", JDWP_Tag_THREAD_GROUP)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineObject)
				)
			elseif string.sub(Descriptor, 1, 1) == '[' then
				Writer:WriteFixed("I8", JDWP_Tag_ARRAY)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineArrayObject)
				)
			elseif string.sub(Descriptor, 1, 1) == 'L' then
				Writer:WriteFixed("I8", JDWP_Tag_OBJECT)
				Writer:WriteFixed(
					"I32",
					if Value == NULL then 0
						else InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value :: JVMTypes.JavaVirtualMachineObject)
				)
			elseif Descriptor == "I" then
				Writer:WriteFixed("I8", JDWP_Tag_INT)
				Writer:WriteFixed("I32", Value :: number)
			else
				error(Descriptor)
			end
		end
		
		const function ReadJDWPLocation(Reader: BufferReader.BufferReader): (JVMTypes.JDWPLocation?, number?)
			const Kind = Reader:ReadFixed("I8")
			const Class, Error = GetReferenceTypeByID(Reader:ReadFixed("I32"))
			if Error then
				return nil, Error
			end
			assert(Class)
			const Method, Error = GetMethodByID(Reader:ReadFixed("I32"))
			if Error then
				return nil, Error
			end
			assert(Method)
			Reader:ReadFixed("I32")
			const BCI = Reader:ReadFixed("I32")
			return {
				Kind = if Kind == 1 then "CLASS" elseif Kind == 2 then "INTERFACE" else "ARRAY",
				Class = Class,
				Method = Method,
				Location = BCI
			}, nil
		end
		
		const GCJail: { [JVMTypes.JavaVirtualMachineObject]: boolean } = {}
		const function Command(
			Server: JVMDebug.DebugServer,
			Reader: BufferReader.BufferReader, ID: number, Flags: number, CommandSet: number, Command: number
		): boolean?
			assert(PreJVM.Debugging)
			if CommandSet == 1 then
				if Command == 1 then
					print("VirtualMachine / Version")
					-- TODO: VM_DEAD
					-- TODO: vm.version = 25.0.0.0
					-- TODO: java.vm.name = BEG EAMCORE
					const Description = "BEG EAMCORE Cleanroom Java Virtual Machine, Class Libraries, and JDWP Implementation"
					const VMVersion = "25.0.0.0"
					const JavaVMName = "BEG EAMCORE"
					const Data = BufferWriter((5 * 4) + #Description + #VMVersion + #JavaVMName)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #Description); Data:WriteString(Description)
					Data:WriteFixed("I32", 25)
					Data:WriteFixed("I32", 0)
					Data:WriteFixed("I32", #VMVersion); Data:WriteString(VMVersion)
					Data:WriteFixed("I32", #JavaVMName); Data:WriteString(JavaVMName)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 2 then
					print("VirtualMachine / ClassesBySignature")
					local Find = Reader:ReadString(Reader:ReadFixed("U32"))
					if string.sub(Find, 1,1) == '[' then
						error(Find)
					end
					Find = ClassFileNameToBinaryName(string.sub(Find, 2, #Find - 1))
					const Results: { JVMTypes.JavaVirtualMachineClass } = {}
					for _, Classes in PreJVM.MethodArea.ClassLoaders do
						for Name, Class in Classes do
							if Name == Find then
								table.insert(Results, Class)
							end
						end
					end
					const Data = buffer.create(4 + (9 * #Results))
					local Offset = 0
					buffer.writeu32(Data, Offset, #Results); BufferCommon.Reverse32(Data, Offset); Offset += 4
					for _, Class in Results do
						buffer.writeu8(
							Data, Offset,
							if Class.File.AccessFlags.ACC_INTERFACE then 2
								elseif Class.Type == "ARRAY" then 3
								else 1
						); Offset += 1
						InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, Class)
						buffer.writeu32(
							Data, Offset,
							PreJVM.Debugging.IDs.ReferenceTypes.Values[Class]
						); BufferCommon.Reverse32(Data, Offset); Offset += 4
						buffer.writeu32(
							Data, Offset,
							JDWPStatus(Class)
						); BufferCommon.Reverse32(Data, Offset); Offset += 4
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 3 then
					print("VirtualMachine / AllClasses")
					const PreData = {}
					local DataSize = 4
					for _, Classes in PreJVM.MethodArea.ClassLoaders do
						for _, Class in Classes do
							InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, Class)
							const RefTypeTag = JDWPTypeTag(Class)
							const TypeID = PreJVM.Debugging.IDs.ReferenceTypes.Values[Class]
							local Signature = JDWPSignature(Class)
							const Status = JDWPStatus(Class)
							DataSize += 13 + #Signature
							table.insert(PreData, { RefTypeTag, TypeID, Signature, Status })
						end
					end
					const Data = buffer.create(DataSize)
					local Offset = 0
					buffer.writeu32(Data, Offset, #PreData); BufferCommon.Reverse32(Data, Offset); Offset += 4
					for _, DataEntry in PreData do
						buffer.writeu8(Data, Offset, DataEntry[1]); Offset += 1
						buffer.writei32(Data, Offset, DataEntry[2]); BufferCommon.Reverse32(Data, Offset); Offset += 4
						buffer.writeu32(Data, Offset, #DataEntry[3]); BufferCommon.Reverse32(Data, Offset); Offset += 4
						buffer.writestring(Data, Offset, DataEntry[3]); Offset += #DataEntry[3]
						buffer.writeu32(Data, Offset, DataEntry[4]); BufferCommon.Reverse32(Data, Offset); Offset += 4
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 4 then
					print("VirtualMachine / AllThreads")
					-- TODO: VM_DEAD
					local Count = 0
					for _, _ in PreJVM.Threads do
						Count += 1
					end
					const Data = buffer.create(4 + (4 * Count))
					local Offset = 0
					buffer.writeu32(Data, Offset, Count); BufferCommon.Reverse32(Data, Offset); Offset += 4
					for Thread, _ in PreJVM.Threads do
						InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Thread.BackingThread)
						const ID = PreJVM.Debugging.IDs.Objects.Values[Thread.BackingThread]
						buffer.writei32(Data, Offset, ID); BufferCommon.Reverse32(Data, Offset); Offset += 4
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 5 then
					print("VirtualMachine / TopLevelThreadGroups")
					-- TODO: VM_DEAD
					const Data = buffer.create(4 + (4 * #PreJVM.Debugging.ParentlessThreadGroups))
					local Offset = 0
					buffer.writeu32(Data, Offset, #PreJVM.Debugging.ParentlessThreadGroups); BufferCommon.Reverse32(Data, Offset); Offset += 4
					for _, ThreadGroup in PreJVM.Debugging.ParentlessThreadGroups do
						InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, ThreadGroup)
						buffer.writei32(Data, Offset, PreJVM.Debugging.IDs.Objects.Values[ThreadGroup])
						BufferCommon.Reverse32(Data, Offset)
						Offset += 4
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 7 then
					print("VirtualMachine / IDSizes")
					-- TODO: VM_DEAD
					const IDSizes = buffer.create(4 * 5)
					buffer.writeu32(IDSizes, 0, 4)
					BufferCommon.Reverse32(IDSizes, 0)
					buffer.writeu32(IDSizes, 4, 4)
					BufferCommon.Reverse32(IDSizes, 4)
					buffer.writeu32(IDSizes, 8, 4)
					BufferCommon.Reverse32(IDSizes, 8)
					buffer.writeu32(IDSizes, 12, 4)
					BufferCommon.Reverse32(IDSizes, 12)
					buffer.writeu32(IDSizes, 16, 4)
					BufferCommon.Reverse32(IDSizes, 16)
					Server:SendReply(ID, 0, JDWP_Error_NONE, IDSizes)
					return nil
				elseif Command == 8 then
					print("VirtualMachine / Suspend")
					--TODO: VM_DEAD
					for Thread, _ in PreJVM.Threads do
						Thread.Suspended += 1
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 9 then
					print("VirtualMachine / Resume")
					--TODO: VM_DEAD
					for Thread, _ in PreJVM.Threads do
						Thread.Suspended = math.max(0, Thread.Suspended - 1)
						if Thread.Suspended == 0 then
							local OK, err = coroutine.resume(Thread.BackingRoutine)
							if not OK then
								warn("Thread could not be resumed:", err)
								PreJVM.Threads[Thread] = nil
							end
						end
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 11 then
					print("VirtualMachine / CreateString")
					const String = Reader:ReadString(Reader:ReadFixed("I32"))
					const NewString, Throwable = PreJVM:CreateString(DebuggerExecutive, String)
					if Throwable then
						Server:SendReply(ID, 0, JDWP_Error_INTERNAL)
						return nil
					end
					assert(NewString)
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, NewString))
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 12 then
					print("VirtualMachine / Capabilities")
					const Data = buffer.create(7)
					buffer.writeu8(Data, 2, 1)
					buffer.writeu8(Data, 3, 1)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 17 then
					print("VirtualMachine / CapabilitiesNew")
					const Data = BufferWriter(32)
					Data:WriteFixed("I8", 0) -- canWatchFieldModification
					Data:WriteFixed("I8", 0) -- canWatchFieldAccess
					Data:WriteFixed("I8", 1) -- canGetBytecodes
					Data:WriteFixed("I8", 1) -- canGetSyntheticAttribute
					Data:WriteFixed("I8", 0) -- canGetOwnedMonitorInfo
					Data:WriteFixed("I8", 0) -- canGetCurrentContendedMonitor
					Data:WriteFixed("I8", 0) -- canGetMonitorInfo
					Data:WriteFixed("I8", 0) -- canRedefineClasses
					Data:WriteFixed("I8", 0) -- canAddMethod
					Data:WriteFixed("I8", 0) -- canUnrestrictedlyRedefineClasses
					Data:WriteFixed("I8", 1) -- canPopFrames
					Data:WriteFixed("I8", 0) -- canUseInstanceFilters
					Data:WriteFixed("I8", 1) -- canGetSourceDebugExtension
					Data:WriteFixed("I8", 0) -- canRequestVMDeathEvent
					Data:WriteFixed("I8", 0) -- canSetDefaultStratum
					Data:WriteFixed("I8", 0) -- canGetInstanceInfo
					Data:WriteFixed("I8", 0) -- canRequestMonitorEvents
					Data:WriteFixed("I8", 0) -- canGetMonitorFrameInfo
					Data:WriteFixed("I8", 0) -- canUseSourceNameFilters
					Data:WriteFixed("I8", 1) -- canGetConstantPool
					Data:WriteFixed("I8", 1) -- canForceEarlyReturn
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Data:WriteFixed("I8", 0)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				end
			elseif CommandSet == 2 then
				if Command == 1 then
					print("ReferenceType / Signature")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					const Signature = JDWPSignature(ReferenceType)
					Data:WriteFixed("I32", #Signature); Data:WriteString(Signature)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 2 then
					print("ReferenceType / ClassLoader")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = buffer.create(4)
					if ReferenceType.DefiningLoader then
						error("TODO: CLASSLOADER")
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 4 then
					print("ReferenceType / Fields")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4 + (#ReferenceType.File.Fields * 16))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #ReferenceType.File.Fields)
					for _, Field in ReferenceType.File.Fields do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Fields, Field))
						Data:WriteFixed("I32", #Field.Name.Value); Data:WriteString(Field.Name.Value)
						Data:WriteFixed("I32", #Field.Descriptor.Value); Data:WriteString(Field.Descriptor.Value)
						local Flags = 0
						for _, Flag in Field.AccessFlags do
							Flags = bit32.bor(Flags, Flag)
						end
						for _, Attribute in Field.Attributes do
							if Attribute.Name.Value == "Synthetic" then
								Flags = bit32.bor(Flags, 0xF0000000)
								break
							end
						end
						Data:WriteFixed("I32", Flags)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 5 then
					print("ReferenceType / Methods")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4 + (#ReferenceType.Methods * 16))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #ReferenceType.Methods)
					for _, Method in ReferenceType.Methods do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Methods, Method))
						Data:WriteFixed("I32", #Method.File.Name.Value); Data:WriteString(Method.File.Name.Value)
						Data:WriteFixed("I32", #Method.File.Descriptor.Value); Data:WriteString(Method.File.Descriptor.Value)
						local Flags = 0
						for _, Flag in Method.File.AccessFlags do
							Flags = bit32.bor(Flags, Flag)
						end
						for _, Attribute in Method.File.Attributes do
							if Attribute.Name.Value == "Synthetic" then
								Flags = bit32.bor(Flags, 0xF0000000)
								break
							end
						end
						Data:WriteFixed("I32", Flags)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 6 then
					print("ReferenceType / GetValues")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Fields: { JVMTypes.JavaVirtualMachineField } = {}
					for I = 1, Reader:ReadFixed("I32") do
						const FieldID = Reader:ReadFixed("I32")
						const Field = PreJVM.Debugging.IDs.Fields.Indices[FieldID]
						if not Field then
							Server:SendReply(ID, 0, JDWP_Error_INVALID_FIELDID)
							return nil
						end
						const StaticField = ReferenceType:GetField(Field.Name.Value, Field.Descriptor.Value)
						if not StaticField then
							Server:SendReply(ID, 0, JDWP_Error_INVALID_FIELDID)
							return nil
						end
						Fields[I] = StaticField
					end
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #Fields)
					for _, Field in Fields do
						WriteValue(Data, Field.File.Descriptor.Value, Field.Value)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 7 then
					print("ReferenceType / SourceFile")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					local SourceFileAttribute: Types.SourceFileAttribute? = nil
					for _, Attribute in ReferenceType.File.Attributes do
						if Attribute.Name.Value == "SourceFile" then
							SourceFileAttribute = Attribute :: Types.SourceFileAttribute
							break
						end
					end
					if SourceFileAttribute then
						const Data = BufferWriter(4 + #SourceFileAttribute.SourceFile.Value)
						Data.Endian = "BIG"
						Data:WriteFixed("I32", #SourceFileAttribute.SourceFile.Value)
						Data:WriteString(SourceFileAttribute.SourceFile.Value)
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return nil
					end
					Server:SendReply(ID, 0, JDWP_Error_ABSENT_INFORMATION)
					return nil
				elseif Command == 9 then
					print("ReferenceType / Status")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", JDWPStatus(ReferenceType))
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 10 then
					print("ReferenceType / Interfaces")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4 + (4 * #ReferenceType.SuperInterfaces))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #ReferenceType.SuperInterfaces)
					for _, Interface in ReferenceType.SuperInterfaces do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, Interface))
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 12 then
					print("ReferenceType / SourceDebugExtension")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					local SourceDebugExtension
					for _, Attribute in ReferenceType.File.Attributes do
						if Attribute.Name.Value == "SourceDebugAttribute" then
							error("SDA todo")
						end
					end
					Server:SendReply(ID, 0, JDWP_Error_ABSENT_INFORMATION)
					return nil
				elseif Command == 14 then
					print("ReferenceType / FieldsWithGeneric")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4 + (#ReferenceType.File.Fields * 16))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #ReferenceType.File.Fields)
					for _, Field in ReferenceType.File.Fields do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Fields, Field))
						Data:WriteFixed("I32", #Field.Name.Value); Data:WriteString(Field.Name.Value)
						Data:WriteFixed("I32", #Field.Descriptor.Value); Data:WriteString(Field.Descriptor.Value)
						Data:WriteFixed("I32", 0) -- TODO: GENERICS
						local Flags = 0
						for _, Flag in Field.AccessFlags do
							Flags = bit32.bor(Flags, Flag)
						end
						for _, Attribute in Field.Attributes do
							if Attribute.Name.Value == "Synthetic" then
								Flags = bit32.bor(Flags, 0xF0000000)
								break
							end
						end
						Data:WriteFixed("I32", Flags)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil

				elseif Command == 15 then
					print("ReferenceType / MethodsWithGeneric")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4 + (#ReferenceType.Methods * 16))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #ReferenceType.Methods)
					for _, Method in ReferenceType.Methods do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Methods, Method))
						WriteJDWPString(Data, Method.File.Name.Value)
						WriteJDWPString(Data, Method.File.Descriptor.Value)
						WriteJDWPString(Data, "") -- TODO generics
						local Flags = 0
						for _, Flag in Method.File.AccessFlags do
							Flags = bit32.bor(Flags, Flag)
						end
						for _, Attribute in Method.File.Attributes do
							if Attribute.Name.Value == "Synthetic" then
								Flags = bit32.bor(Flags, 0xF0000000)
								break
							end
						end
						Data:WriteFixed("I32", Flags)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				end
			elseif CommandSet == 3 then
				if Command == 1 then
					print("ClassType / Superclass")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					if ReferenceType.Super then
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, ReferenceType.Super))
					else
						Data:WriteFixed("I32", 0)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 3 then
					print("ClassType / InvokeMethod")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const MethodID = Reader:ReadFixed("I32")
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)
					const Arguments = {}
					for I = 1, Reader:ReadFixed("I32") do
						const Value, Error = DecodeValue(Reader)
						if Error then
							Server:SendReply(ID, 0, Error)
							return nil
						end
						assert(Value)
						Arguments[I - 1] = Value
					end
					const Options = Reader:ReadFixed("I32")
					if bit32.btest(Options, JDWP_InvokeOptions_INVOKE_SINGLE_THREADED) then
						for OtherThread, _ in PreJVM.Threads do
							if OtherThread == Thread.Thread then
								continue
							end
							OtherThread.Suspended = math.max(0, OtherThread.Suspended - 1)
							if OtherThread.Suspended == 0 then
								const OK, err = coroutine.resume(OtherThread.BackingRoutine)
								if not OK then
									warn("Thread could not be resumed:", err)
									PreJVM.Threads[OtherThread] = nil
								end
							end
						end
					end
					const SavedLocal = Thread.Thread.Suspended
					Thread.Thread.Suspended = 0
					table.insert(
						Thread.Thread.Frames,
						Thread.Thread:CreateFrame(Method, Arguments)
					)
					const function Evaluate()
						const Data = BufferWriter(6)
						Data.Endian = "BIG"
						const Exec = Thread.Thread:Execute()
						if Exec.Exception then
							const End = string.find(Method.File.Descriptor.Value, '%)')
							assert(End)
							WriteValue(Data, string.sub(Method.File.Descriptor.Value, End + 1), NULL)
							WriteValue(Data, JDWPSignature(Exec.Exception.Class), Exec.Exception)
							Thread.Thread.Suspended = SavedLocal
							Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
							return
						end
						const End = string.find(Method.File.Descriptor.Value, '%)')
						assert(End)
						WriteValue(Data, string.sub(Method.File.Descriptor.Value, End + 1), Exec.Return)
						WriteValue(Data, 'Ljava/lang/Object;', NULL)
						Thread.Thread.Suspended = SavedLocal
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return
					end
					const OK, err = coroutine.resume(coroutine.create(Evaluate))
					print(OK, err)
					return nil
				elseif Command == 4 then
					print("ClassType / NewInstance")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const MethodID = Reader:ReadFixed("I32")
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)
					const NewInstance = ReferenceType:NewObjectUninitialized()
					const Arguments: { JVMTypes.MethodTypes } = { [0] = NewInstance }
					for I = 1, Reader:ReadFixed("I32") do
						const Value, Error = DecodeValue(Reader)
						if Error then
							Server:SendReply(ID, 0, Error)
							return nil
						end
						assert(Value)
						Arguments[I] = Value
					end
					const Options = Reader:ReadFixed("I32")
					if bit32.btest(Options, JDWP_InvokeOptions_INVOKE_SINGLE_THREADED) then
						for OtherThread, _ in PreJVM.Threads do
							if OtherThread == Thread.Thread then
								continue
							end
							OtherThread.Suspended = math.max(0, OtherThread.Suspended - 1)
							if OtherThread.Suspended == 0 then
								const OK, err = coroutine.resume(OtherThread.BackingRoutine)
								if not OK then
									warn("Thread could not be resumed:", err)
									PreJVM.Threads[OtherThread] = nil
								end
							end
						end
					end
					const SavedLocal = Thread.Thread.Suspended
					Thread.Thread.Suspended = 0
					table.insert(
						Thread.Thread.Frames,
						Thread.Thread:CreateFrame(Method, Arguments)
					)
					const function Evaluate()
						const Data = BufferWriter(10)
						Data.Endian = "BIG"
						const Exec = Thread.Thread:Execute()
						if Exec.Exception then
							WriteValue(Data, 'Ljava/lang/Object;', NULL)
							WriteValue(Data, JDWPSignature(Exec.Exception.Class), Exec.Exception)
							Thread.Thread.Suspended = SavedLocal
							Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
							return
						end
						WriteValue(Data, JDWPSignature(ReferenceType), NewInstance)
						WriteValue(Data, 'Ljava/lang/Object;', NULL)
						Thread.Thread.Suspended = SavedLocal
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return
					end
					const OK, err = coroutine.resume(coroutine.create(Evaluate))
					print(OK, err)
					return nil
				end
			elseif CommandSet == 6 then
				if Command == 1 then
					print("Method / LineTable")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const MethodID = Reader:ReadFixed("I32")

					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)

					local CodeAttribute: Types.CodeAttribute? = nil
					local LineNumberTableAttribute: Types.LineNumberTableAttribute? = nil
					for _, Attribute in Method.File.Attributes do
						if Attribute.Name.Value == "Code" then
							CodeAttribute = Attribute :: Types.CodeAttribute
							for _, Attribute in (Attribute :: Types.CodeAttribute).Attributes do
								if Attribute.Name.Value == "LineNumberTable" then
									LineNumberTableAttribute = Attribute :: Types.LineNumberTableAttribute
									break
								end
							end
						end
					end
					const Data = BufferWriter(20 + (if LineNumberTableAttribute then #LineNumberTableAttribute.LineNumberTable * 12 else 0))
					Data.Endian = "BIG"
					if Method.File.AccessFlags.ACC_NATIVE then
						Data:WriteFixed("I32", -1)
						Data:WriteFixed("I32", -1)
						Data:WriteFixed("I32", -1)
						Data:WriteFixed("I32", -1)
					else
						assert(CodeAttribute)
						Data:WriteFixed("I32", 0)
						Data:WriteFixed("I32", 0)
						local Highest = 0
						for BCI, _ in CodeAttribute.Code do
							if BCI > Highest then
								Highest = BCI
							end
						end
						Data:WriteFixed("I32", 0)
						Data:WriteFixed("I32", Highest)
					end
					if LineNumberTableAttribute then
						Data:WriteFixed("I32", #LineNumberTableAttribute.LineNumberTable)
						for _, Entry in LineNumberTableAttribute.LineNumberTable do
							Data:WriteFixed("I32", 0)
							Data:WriteFixed("I32", Entry.StartPC)
							Data:WriteFixed("I32", Entry.LineNumber)
						end
					else
						Data:WriteFixed("I32", 0)
					end

					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 3 then
					print("Method / Bytecodes")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const MethodID = Reader:ReadFixed("I32")

					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)
					
					local CodeAttribute: Types.CodeAttribute? = nil
					for _, Attribute in Method.File.Attributes do
						if Attribute.Name.Value == "Code" then
							CodeAttribute = Attribute :: Types.CodeAttribute
						end
					end
					if not CodeAttribute then
						Server:SendReply(ID, 0, JDWP_Error_ABSENT_INFORMATION)
						return nil
					end
					const Data = BufferWriter(4 + buffer.len(CodeAttribute.CodeBuffer))
					Data.Endian = "BIG"
					Data:WriteFixed("I32", buffer.len(CodeAttribute.CodeBuffer))
					Data:WriteBuffer(CodeAttribute.CodeBuffer)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 5 then
					print("Method / VariableTableWithGeneric")
					const ReferenceTypeID = Reader:ReadFixed("I32")
					const MethodID = Reader:ReadFixed("I32")

					const ReferenceType, Error = GetReferenceTypeByID(ReferenceTypeID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(ReferenceType)
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)

					local CodeAttribute: Types.CodeAttribute? = nil
					local LocalVariableTableAttribute: Types.LocalVariableTableAttribute? = nil
					for _, Attribute in Method.File.Attributes do
						if Attribute.Name.Value == "Code" then
							CodeAttribute = Attribute :: Types.CodeAttribute
							for _, Attribute in (Attribute :: Types.CodeAttribute).Attributes do
								if Attribute.Name.Value == "LocalVariableTable" then
									LocalVariableTableAttribute = Attribute :: Types.LocalVariableTableAttribute
									break
								end
							end
						end
					end
					if LocalVariableTableAttribute then
						const Data = BufferWriter(8 + (if LocalVariableTableAttribute then #LocalVariableTableAttribute.LocalVariableTable * 28 else 0))
						Data.Endian = "BIG"
						local Words = 0
						for _, Entry in LocalVariableTableAttribute.LocalVariableTable do
							if Entry.Descriptor.Value == "D" or Entry.Descriptor.Value == "J" then
								Words += 2
							else
								Words += 1
							end
						end
						Data:WriteFixed("I32", Words)
						Data:WriteFixed("I32", #LocalVariableTableAttribute.LocalVariableTable)
						for _, Entry in LocalVariableTableAttribute.LocalVariableTable do
							Data:WriteFixed("I32", 0) -- TODO long
							Data:WriteFixed("I32", Entry.StartPC)
							Data:WriteFixed("I32", #Entry.Name.Value); Data:WriteString(Entry.Name.Value)
							Data:WriteFixed("I32", #Entry.Descriptor.Value); Data:WriteString(Entry.Descriptor.Value)
							Data:WriteFixed("I32", 0) -- TODO Generics
							Data:WriteFixed("I32", Entry.Length)
							Data:WriteFixed("I32", Entry.Index)
						end

						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return nil
					else
						Server:SendReply(ID, 0, JDWP_Error_ABSENT_INFORMATION)
						return nil
					end
				end
			elseif CommandSet == 9 then
				if Command == 1 then
					print("ObjectReference / ReferenceType")
					const ObjectID = Reader:ReadFixed("I32")
					const Object = PreJVM.Debugging.IDs.Objects.Indices[ObjectID]
					if not Object then
						print("E", ObjectID)
						Server:SendReply(ID, 0, JDWP_Error_INVALID_OBJECT)
						return nil
					end
					const Data = buffer.create(5)
					buffer.writeu8(Data, 0, if Object.Class.File.AccessFlags.ACC_INTERFACE then 2
						elseif Object.Class.Type == "ARRAY" then 3
						else 1)
					InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, Object.Class)
					buffer.writei32(Data, 1, PreJVM.Debugging.IDs.ReferenceTypes.Values[Object.Class])
					BufferCommon.Reverse32(Data, 1)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 2 then
					print("ObjectReference / GetValues")
					const ObjectID = Reader:ReadFixed("I32")
					const Object = PreJVM.Debugging.IDs.Objects.Indices[ObjectID]
					if not Object then
						print("E", ObjectID)
						Server:SendReply(ID, 0, JDWP_Error_INVALID_OBJECT)
						return nil
					end
					const Fields = {}
					for I = 1, Reader:ReadFixed("I32") do
						const FieldRef, Error = GetFieldByID(Reader:ReadFixed("I32"))
						if Error then
							Server:SendReply(ID, 0, Error)
							return nil
						end
						assert(FieldRef)
						const Field = Object:GetField(FieldRef.Name.Value, FieldRef.Descriptor.Value)
						if not Field then
							Server:SendReply(ID, 0, JDWP_Error_INVALID_FIELDID)
							return nil
						end
						Fields[I] = Field
					end
					const Data = BufferWriter(4 + #Fields)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #Fields)
					for _, Field in Fields do
						WriteValue(Data, Field.File.Descriptor.Value, Field.Value)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 6 then
					print("ObjectReference / InvokeMethod")
					const ObjectID = Reader:ReadFixed("I32")
					const Object, Error = GetObjectByID(ObjectID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Object)
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const ClassID = Reader:ReadFixed("I32")
					const Class, Error = GetReferenceTypeByID(ClassID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Class)
					const MethodID = Reader:ReadFixed("I32")
					const Method, Error = GetMethodByID(MethodID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Method)
					const Arguments: { JVMTypes.MethodTypes } = { [0] = Object }
					for I = 1, Reader:ReadFixed("I32") do
						const Value, Error = DecodeValue(Reader)
						if Error then
							Server:SendReply(ID, 0, Error)
							return nil
						end
						assert(Value)
						Arguments[I] = Value
					end
					const Options = Reader:ReadFixed("I32")
					if bit32.btest(Options, JDWP_InvokeOptions_INVOKE_SINGLE_THREADED) then
						for OtherThread, _ in PreJVM.Threads do
							if OtherThread == Thread.Thread then
								continue
							end
							OtherThread.Suspended = math.max(0, OtherThread.Suspended - 1)
							if OtherThread.Suspended == 0 then
								const OK, err = coroutine.resume(OtherThread.BackingRoutine)
								if not OK then
									warn("Thread could not be resumed:", err)
									PreJVM.Threads[OtherThread] = nil
								end
							end
						end
					end
					const SavedLocal = Thread.Thread.Suspended
					Thread.Thread.Suspended = 0
					table.insert(
						Thread.Thread.Frames,
						Thread.Thread:CreateFrame(Method, Arguments)
					)
					const function Evaluate()
						const Data = BufferWriter(6)
						Data.Endian = "BIG"
						const Exec = Thread.Thread:Execute()
						if Exec.Exception then
							const End = string.find(Method.File.Descriptor.Value, '%)')
							assert(End)
							WriteValue(Data, string.sub(Method.File.Descriptor.Value, End + 1), NULL)
							WriteValue(Data, JDWPSignature(Exec.Exception.Class), Exec.Exception)
							Thread.Thread.Suspended = SavedLocal
							Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
							return
						end
						const End = string.find(Method.File.Descriptor.Value, '%)')
						assert(End)
						WriteValue(Data, string.sub(Method.File.Descriptor.Value, End + 1), Exec.Return)
						WriteValue(Data, 'Ljava/lang/Object;', NULL)
						Thread.Thread.Suspended = SavedLocal
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return
					end
					const OK, err = coroutine.resume(coroutine.create(Evaluate))
					print(OK, err)
					return nil
				elseif Command == 7 then
					print("ObjectReference / DisableCollection")
					const ObjectID = Reader:ReadFixed("I32")
					const Object = PreJVM.Debugging.IDs.Objects.Indices[ObjectID]
					if not Object then
						print("E", ObjectID)
						Server:SendReply(ID, 0, JDWP_Error_INVALID_OBJECT)
						return nil
					end
					GCJail[Object] = true
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				end
			elseif CommandSet == 10 then
				if Command == 1 then
					print("StringReference / Value")
					const ObjectID = Reader:ReadFixed("I32")
					const Object = PreJVM.Debugging.IDs.Objects.Indices[ObjectID]
					if not Object then
						print("E", ObjectID)
						Server:SendReply(ID, 0, JDWP_Error_INVALID_OBJECT)
						return nil
					end
					
					const StringValue = Object:GetField("value", "[C").Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
					const String = DecodeCharBuffer(StringValue.Data)
					const Data = BufferWriter(4 + #String)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #String); Data:WriteString(String)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				end
			elseif CommandSet == 11 then
				if Command == 1 then
					print("ThreadReference / Name")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					table.insert(
						DebuggerExecutive.Frames,
						DebuggerExecutive:CreateFrame(
							Thread.Class:GetMethod("getName", "()Ljava/lang/String;") or error("***"),
							{ [0] = Thread }
						)
					)
					const Exec = DebuggerExecutive:Execute()
					if Exec.Exception then
						Server:SendReply(ID, 0, JDWP_Error_INTERNAL)
						return nil
					end

					local String: string
					if Exec.Return == NULL then
						String = "null"
					else
						const StringValue = (Exec.Return :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C").Value
						const StringArray = (StringValue :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data
						String = DecodeCharBuffer(StringArray)
					end

					const Data = buffer.create(4 + #String)
					
					local Offset = 0
					buffer.writeu32(Data, Offset, #String); BufferCommon.Reverse32(Data, Offset); Offset += 4
					buffer.writestring(Data, Offset, String)
					
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 2 then
					print("ThreadReference / Suspend")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					
					Thread.Thread.Suspended += 1
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 3 then
					print("ThreadReference / Resume")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)

					Thread.Thread.Suspended = math.max(0, Thread.Thread.Suspended - 1)
					if Thread.Thread.Suspended == 0 then
						const OK, err = coroutine.resume(Thread.Thread.BackingRoutine)
						if not OK then
							warn("Thread could not be resumed:", err)
							PreJVM.Threads[Thread.Thread] = nil
						end
					end

					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 4 then
					print("ThreadReference / Status")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)

					const Data = BufferWriter(8)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", if PreJVM.Threads[Thread.Thread] then 1 else 0)
					Data:WriteFixed("I32", if Thread.Thread.Suspended > 0 then 0x1 else 0)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 5 then
					print("ThreadReference / ThreadGroup")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)

					table.insert(
						DebuggerExecutive.Frames,
						DebuggerExecutive:CreateFrame(
							Thread.Class:GetMethod("getThreadGroup", "()Ljava/lang/ThreadGroup;") or error("***"),
							{ [0] = Thread }
						)
					)
					const Exec = DebuggerExecutive:Execute()
					if Exec.Exception then
						Server:SendReply(ID, 0, JDWP_Error_INTERNAL)
						return nil
					end
					
					const Data = buffer.create(4)
					if Exec.Return ~= NULL then
						const Return = Exec.Return :: JVMTypes.JavaVirtualMachineObject
						InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Return)
						buffer.writei32(Data, 0, PreJVM.Debugging.IDs.Objects.Values[Return]); BufferCommon.Reverse32(Data, 0)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 6 then
					print("ThreadReference / Frames")
					const ThreadID = Reader:ReadFixed("I32")
					const StartFrame = Reader:ReadFixed("I32")
					const Length = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const Data = BufferWriter(4 + (#Thread.Thread.Frames * 21))
					Data.Endian = "BIG"
					const Retrieved = table.move(
						Thread.Thread.Frames, StartFrame + 1, if StartFrame == -1 then #Thread.Thread.Frames else StartFrame + 1 + Length,
						1
					)
					Data:WriteFixed("I32", #Retrieved)
					for _, Frame in Retrieved do
						Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Frames, Frame))
						WriteJDWPLocation(PreJVM.Debugging, Data, Frame.Method.Class, Frame.Method, if Frame.Kind == "JVM" then (Frame :: JVMTypes.JavaVirtualMachineThreadFrameJVM).BCI else 0)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 7 then
					print("ThreadReference / FrameCount")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", #Thread.Thread.Frames)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 10 then
					print("ThreadReference / Stop")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const ObjectID = Reader:ReadFixed("I32")
					const Object, Error = GetObjectByID(ObjectID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Object)
					
					const Frame = Thread.Thread.Frames[#Thread.Thread.Frames] :: JVMTypes.JavaVirtualMachineThreadFrameJVM
					Frame.BCI = -1
					Frame.Exception = Object

					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 12 then
					print("ThreadReference / SuspendCount")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)

					const Data = buffer.create(4)
					buffer.writeu32(Data, 0, Thread.Thread.Suspended); BufferCommon.Reverse32(Data, 0)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				elseif Command == 14 then
					print("ThreadReference / ForceEarlyReturn")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					const Value, Error = DecodeValue(Reader)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end

					const Frame = Thread.Thread.Frames[#Thread.Thread.Frames] :: JVMTypes.JavaVirtualMachineThreadFrameJVM
					Frame.BCI = -1
					Frame.Return = Value
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 15 then
					print("ThreadReference / IsVirtual")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Thread)
					
					const Data = buffer.create(1) -- TODO VIRTUAL
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				end
			elseif CommandSet == 12 then
				if Command == 1 then
					print("ThreadGroupReference / Name")
					const ThreadGroupID = Reader:ReadFixed("I32")
					const ThreadGroup = PreJVM.Debugging.IDs.Objects.Indices[ThreadGroupID] :: JVMTypes.JavaVirtualMachineObject
					if not ThreadGroup then
						print("E", ThreadGroupID)
						Server:SendReply(ID, 0, JDWP_Error_INVALID_THREAD_GROUP)
						return nil
					end

					table.insert(
						DebuggerExecutive.Frames,
						DebuggerExecutive:CreateFrame(
							ThreadGroup.Class:GetMethod("getName", "()Ljava/lang/String;") or error("***"),
							{ [0] = ThreadGroup }
						)
					)
					const Exec = DebuggerExecutive:Execute()
					if Exec.Exception then
						Server:SendReply(ID, 0, JDWP_Error_INTERNAL)
						return nil
					end

					const StringValue = (Exec.Return :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C").Value
					const StringArray = (StringValue :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data
					const String = DecodeCharBuffer(StringArray)

					const Data = buffer.create(4 + #String)

					local Offset = 0
					buffer.writeu32(Data, Offset, #String); BufferCommon.Reverse32(Data, Offset); Offset += 4
					buffer.writestring(Data, Offset, String)

					Server:SendReply(ID, 0, JDWP_Error_NONE, Data)
					return nil
				end
			elseif CommandSet == 13 then
				if Command == 1 then
					print("ArrayReference / Length")
					const ArrayID = Reader:ReadFixed("I32")
					const Array, Error = GetArrayByID(ArrayID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Array)

					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", Array.ElementCapacity)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 2 then
					print("ArrayReference / GetValue")
					const ArrayID = Reader:ReadFixed("I32")
					const Array, Error = GetArrayByID(ArrayID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end
					assert(Array)
					const FirstIndex, Length = Reader:ReadFixed("I32"), Reader:ReadFixed("I32")
					if Array.Class.ComponentClass == PreJVM.PrimitiveBOOLEAN then
						error("bool")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveBYTE then
						error("byte")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveCHAR then
						const Data = BufferWriter(5 + (2 * Length))
						Data.Endian = "BIG"
						Data:WriteFixed("I8", JDWP_Tag_CHAR)
						Data:WriteFixed("I32", Length)
						for Offset = (FirstIndex * 2), (FirstIndex + (Length - 1)) * 2, 2 do
							Data:WriteFixed(
								"U16",
								buffer.readu16((Array :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data, Offset)
							)
						end
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return nil
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveSHORT then
						error("short")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveINT then
						error("int")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveFLOAT then
						error("float")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveDOUBLE then
						error("double")
					elseif Array.Class.ComponentClass == PreJVM.PrimitiveLONG then
						error("long")
					else
						error("Reference")
						--const Data = BufferWriter(5 * Length)
						--Data.Endian = "BIG"
						--Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						--return nil
					end
				end
			elseif CommandSet == 15 then
				if Command == 1 then
					print("EventRequest / Set")
					const EventKind = Reader:ReadFixed("I8")
					const SuspendPolicy = Reader:ReadFixed("I8")
					const Modifiers: { JVMTypes.EventModifier } = {}
					for I = 1, Reader:ReadFixed("I32") do
						const ModKind = Reader:ReadFixed("I8")
						if ModKind == 13 then
							Modifiers[I] = { Kind = "PlatformThreadsOnly" }
						elseif ModKind == 5 then
							const Match = Reader:ReadString(Reader:ReadFixed("I32"))
							const Modifier: JVMTypes.EventModifierClassMatch = { Kind = "ClassMatch", ClassPattern = Match }
							Modifiers[I] = Modifier
						elseif ModKind == 7 then
							const Location, Error = ReadJDWPLocation(Reader)
							if Error then
								Server:SendReply(ID, 0, Error)
								return nil
							end
							assert(Location)
							const Modifier: JVMTypes.EventModifierLocationOnly = { Kind = "LocationOnly", Location = Location }
							Modifiers[I] = Modifier
						end
					end
					const SuspendPolicyEnum: JVMTypes.SuspendPolicy? = if SuspendPolicy == 0 then "NONE"
						elseif SuspendPolicy == 1 then "EVENT_THREAD"
						elseif SuspendPolicy == 2 then "ALL"
						else nil
					const MonitorEventEnum: JVMTypes.MonitorableEvents? = if EventKind == JDWP_EventKind_SINGLE_STEP then "SINGLE_STEP"
						elseif EventKind == JDWP_EventKind_BREAKPOINT then "BREAKPOINT"
						elseif EventKind == JDWP_EventKind_FRAME_POP then "FRAME_POP"
						elseif EventKind == JDWP_EventKind_EXCEPTION then "EXCEPTION"
						elseif EventKind == JDWP_EventKind_USER_DEFINED then "USER_DEFINED"
						elseif EventKind == JDWP_EventKind_THREAD_START then "THREAD_START"
						elseif EventKind == JDWP_EventKind_THREAD_DEATH then "THREAD_DEATH"
						elseif EventKind == JDWP_EventKind_CLASS_PREPARE then "CLASS_PREPARE"
						elseif EventKind == JDWP_EventKind_CLASS_UNLOAD then "CLASS_UNLOAD"
						elseif EventKind == JDWP_EventKind_CLASS_LOAD then "CLASS_LOAD"
						elseif EventKind == JDWP_EventKind_FIELD_ACCESS then "FIELD_ACCESS"
						elseif EventKind == JDWP_EventKind_FIELD_MODIFICATION then "FIELD_MODIFICATION"
						elseif EventKind == JDWP_EventKind_EXCEPTION_CATCH then "EXCEPTION_CATCH"
						elseif EventKind == JDWP_EventKind_METHOD_ENTRY then "METHOD_ENTRY"
						elseif EventKind == JDWP_EventKind_METHOD_EXIT then "METHOD_EXIT"
						elseif EventKind == JDWP_EventKind_METHOD_EXIT_WITH_RETURN_VALUE then "METHOD_EXIT_WITH_RETURN_VALUE"
						elseif EventKind == JDWP_EventKind_MONITOR_CONTENDED_ENTER then "MONITOR_CONTENDED_ENTER"
						elseif EventKind == JDWP_EventKind_MONITOR_CONTENDED_ENTERED then "MONITOR_CONTENDED_ENTERED"
						elseif EventKind == JDWP_EventKind_MONITOR_WAIT then "MONITOR_WAIT"
						elseif EventKind == JDWP_EventKind_MONITOR_WAITED then "MONITOR_WAITED"
						elseif EventKind == JDWP_EventKind_VM_START then "VM_START"
						elseif EventKind == JDWP_EventKind_VM_DEATH then "VM_DEATH"
						else nil
					if (not SuspendPolicyEnum) or (not MonitorEventEnum) then
						Server:SendReply(ID, 0, JDWP_Error_NOT_IMPLEMENTED)
						return nil
					end
					local Events = PreJVM.Debugging.Monitor[MonitorEventEnum]
					if not Events then
						Events = {}
						PreJVM.Debugging.Monitor[MonitorEventEnum] = Events
					end
					print(MonitorEventEnum, SuspendPolicyEnum)
					const Monitor: JVMTypes.EventMonitor = { SuspendPolicy = SuspendPolicyEnum, Modifiers = Modifiers }
					Events[Monitor] = true
					const Data = BufferWriter(4)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Requests, Monitor))
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 2 then
					print("EventRequest / Clear")
					const EventKind = Reader:ReadFixed("I8")
					const RequestID = Reader:ReadFixed("I32")
					const MonitorEventEnum: JVMTypes.MonitorableEvents? = if EventKind == JDWP_EventKind_SINGLE_STEP then "SINGLE_STEP"
						elseif EventKind == JDWP_EventKind_BREAKPOINT then "BREAKPOINT"
						elseif EventKind == JDWP_EventKind_FRAME_POP then "FRAME_POP"
						elseif EventKind == JDWP_EventKind_EXCEPTION then "EXCEPTION"
						elseif EventKind == JDWP_EventKind_USER_DEFINED then "USER_DEFINED"
						elseif EventKind == JDWP_EventKind_THREAD_START then "THREAD_START"
						elseif EventKind == JDWP_EventKind_THREAD_DEATH then "THREAD_DEATH"
						elseif EventKind == JDWP_EventKind_CLASS_PREPARE then "CLASS_PREPARE"
						elseif EventKind == JDWP_EventKind_CLASS_UNLOAD then "CLASS_UNLOAD"
						elseif EventKind == JDWP_EventKind_CLASS_LOAD then "CLASS_LOAD"
						elseif EventKind == JDWP_EventKind_FIELD_ACCESS then "FIELD_ACCESS"
						elseif EventKind == JDWP_EventKind_FIELD_MODIFICATION then "FIELD_MODIFICATION"
						elseif EventKind == JDWP_EventKind_EXCEPTION_CATCH then "EXCEPTION_CATCH"
						elseif EventKind == JDWP_EventKind_METHOD_ENTRY then "METHOD_ENTRY"
						elseif EventKind == JDWP_EventKind_METHOD_EXIT then "METHOD_EXIT"
						elseif EventKind == JDWP_EventKind_METHOD_EXIT_WITH_RETURN_VALUE then "METHOD_EXIT_WITH_RETURN_VALUE"
						elseif EventKind == JDWP_EventKind_MONITOR_CONTENDED_ENTER then "MONITOR_CONTENDED_ENTER"
						elseif EventKind == JDWP_EventKind_MONITOR_CONTENDED_ENTERED then "MONITOR_CONTENDED_ENTERED"
						elseif EventKind == JDWP_EventKind_MONITOR_WAIT then "MONITOR_WAIT"
						elseif EventKind == JDWP_EventKind_MONITOR_WAITED then "MONITOR_WAITED"
						elseif EventKind == JDWP_EventKind_VM_START then "VM_START"
						elseif EventKind == JDWP_EventKind_VM_DEATH then "VM_DEATH"
						else nil
					if not MonitorEventEnum then
						Server:SendReply(ID, 0, JDWP_Error_INVALID_EVENT_TYPE)
						return nil
					end
					const Entries = PreJVM.Debugging.Monitor[MonitorEventEnum]
					if Entries then
						const Monitor = PreJVM.Debugging.IDs.Requests.Indices[RequestID]
						if Monitor then
							Entries[Monitor] = nil
						end
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				end
			elseif CommandSet == 16 then
				if Command == 1 then
					print("StackFrame / GetValues")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Thread)
					const FrameID = Reader:ReadFixed("I32")
					const Frame, Error = GetFrameByID(FrameID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Frame)
					const InitialLength, Values = Reader:ReadFixed("I32"), {}
					const Data = BufferWriter(4 + InitialLength)
					Data.Endian = "BIG"
					Data:WriteFixed("I32", InitialLength)
					for I = 1, InitialLength do
						const Index = Reader:ReadFixed("I32")
						const Value = Frame.LocalVariables[Index]
						if not Value then
							Server:SendReply(ID, 0, JDWP_Error_INVALID_SLOT)
							return nil
						end
						const Tag = Reader:ReadFixed("I8")
						Data:WriteFixed("I8", Tag)
						if typeof(Value) == "number" then
							if Tag == JDWP_Tag_INT then
								Data:WriteFixed("I32", Value)
								continue
							elseif Tag == JDWP_Tag_CHAR then
								Data:WriteFixed("U16", Value)
								continue
							end
						elseif typeof(Value) == "table" then
							if Tag == JDWP_Tag_OBJECT or Tag == JDWP_Tag_ARRAY then
								Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.Objects, Value))
								continue
							end
						end
						error(Tag)
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				elseif Command == 2 then
					print("StackFrame / SetValues")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Thread)
					const FrameID = Reader:ReadFixed("I32")
					const Frame, Error = GetFrameByID(FrameID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Frame)
					const InitialLength, Values = Reader:ReadFixed("I32"), {}
					for I = 1, InitialLength do
						const Index = Reader:ReadFixed("I32")
						const Value, Error = DecodeValue(Reader)
						if Error then
							Server:SendReply(ID, 0, Error)
							return nil
						end
						Frame.LocalVariables[Index] = Value
					end
					Server:SendReply(ID, 0, JDWP_Error_NONE)
					return nil
				elseif Command == 3 then
					print("StackFrame / ThisObject")
					const ThreadID = Reader:ReadFixed("I32")
					const Thread, Error = GetThreadByID(ThreadID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Thread)
					const FrameID = Reader:ReadFixed("I32")
					const Frame, Error = GetFrameByID(FrameID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(Frame)

					const Data = BufferWriter(5)
					Data.Endian = "BIG"
					if Frame.Method.File.AccessFlags.ACC_NATIVE or Frame.Method.File.AccessFlags.ACC_STATIC then
						WriteValue(Data, "Ljava/lang/Object;", NULL)
						Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
						return nil
					end

					const This = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
					WriteValue(Data, JDWPSignature(This.Class), This)
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				end
			elseif CommandSet == 17 then
				if Command == 1 then
					print("ClassObjectReference / ReflectedType")
					const ClassObjectID = Reader:ReadFixed("I32")
					const ClassObject, Error = GetClassObjectByID(ClassObjectID)
					if Error then
						Server:SendReply(ID, 0, Error)
						return nil
					end	
					assert(ClassObject)
					const Data = BufferWriter(5)
					Data.Endian = "BIG"
					Data:WriteFixed("I8", JDWPTypeTag(ClassObject.Represents))
					Data:WriteFixed("I32", InsertIntoReclaimable(PreJVM.Debugging.IDs.ReferenceTypes, ClassObject.Represents))
					Server:SendReply(ID, 0, JDWP_Error_NONE, Data:AsBuffer())
					return nil
				end
			end

			warn(CommandSet, Command, "?")
			Server:SendReply(ID, 0, JDWP_Error_NOT_IMPLEMENTED)
			return nil
		end
		
		const function Reply(
			Server: JVMDebug.DebugServer,
			Reader: BufferReader.BufferReader, ID: number, Flags: number, ErrorCode: number
		): boolean?
			print(Server, Reader, ID, Flags, ErrorCode)
			return nil
		end
		
		Debugger.SubscribeCommand(Command)
		Debugger.SubscribeReply(Reply)
		PreJVM.Debugging = {
			Server = Debugger,
			
			WriteJDWPString = WriteJDWPString,
			WriteJDWPLocation = WriteJDWPLocation,
			
			ParentlessThreadGroups = {},
			IDs = {
				Objects = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<JVMTypes.JavaVirtualMachineObject>,
				ReferenceTypes = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<JVMTypes.JavaVirtualMachineClass>,
				Methods = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<JVMTypes.JavaVirtualMachineMethod>,
				Fields = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<Types.FieldInfo>,
				Frames = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<JVMTypes.JavaVirtualMachineThreadFrame>,
				Requests = CreateReclaimable() :: JVMTypes.ReclaimableIndexedTable<JVMTypes.EventMonitor>,
			},
			Monitor = {}
		}
	end
	
	return PreJVM
end

const function CreateRBLXWrapper(Frame: JVMTypes.JavaVirtualMachineThreadFrame, For: any): (JVMTypes.JavaVirtualMachineObject?, JVMTypes.JavaVirtualMachineObject?)
	const ObjectClass, Throwable = Frame.Thread.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Object", Frame.Method.Class.DefiningLoader)
	if Throwable then
		return nil, Throwable
	end
	if not ObjectClass then
		error("Impossible branch")
	end
	const RBLX = ObjectClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			ObjectClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = RBLX }
		)
	)
	;(RBLX :: any)._OBJECT = For
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		return nil, Exec.Exception
	end
	return RBLX, nil
end

return {
	Create = CreateJavaVirtualMachine,
	DecodeCharBuffer = DecodeCharBuffer,
	CreateRBLXWrapper = CreateRBLXWrapper,
	ClassFileNameToBinaryName = ClassFileNameToBinaryName,
	
	HandleThreadEdgeException = HandleThreadEdgeException,
	InsertIntoReclaimable = InsertIntoReclaimable,
	
	NULL = NULL
}