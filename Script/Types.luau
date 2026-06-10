local CommonTypes = require(script.Parent["Common Types"])
local BytecodeTypes = require(script.Parent["Bytecode Types"])

export type ClassSource = (ClassName: string) -> buffer

export type Flags<T> = { [T]: number? }

export type ClassFileAccessFlag = 
	| "ACC_PUBLIC"
	| "ACC_FINAL"
	| "ACC_SUPER"
	| "ACC_INTERFACE"
	| "ACC_ABSTRACT"
	| "ACC_SYNTHETIC"
	| "ACC_ANNOTATION"
	| "ACC_ENUM"
	| "ACC_MODULE"

export type ConstantPoolTag =
	| "CONSTANT_Class"
	| "CONSTANT_Fieldref"
	| "CONSTANT_Methodref"
	| "CONSTANT_InterfaceMethodref"
	| "CONSTANT_String"
	| "CONSTANT_Integer"
	| "CONSTANT_Float"
	| "CONSTANT_Long"
	| "CONSTANT_Double"
	| "CONSTANT_NameAndType"
	| "CONSTANT_Utf8"
	| "CONSTANT_MethodHandle"
	| "CONSTANT_MethodType"
	| "CONSTANT_Dynamic"
	| "CONSTANT_InvokeDynamic"
	| "CONSTANT_Module"
	| "CONSTANT_Package"

export type ConstantPoolInfo = {
	Tag: ConstantPoolTag
}

export type ConstantPoolClassInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_Class",
	Name: ConstantPoolUtf8Info
}

export type ConstantPoolRefCommon = ConstantPoolInfo & {
	Class: ConstantPoolClassInfo,
	NameAndType: ConstantPoolNameAndTypeInfo
}

export type ConstantPoolFieldrefInfo = ConstantPoolRefCommon & {
	Tag: "CONSTANT_Fieldref"
}

export type ConstantPoolMethodrefInfo = ConstantPoolRefCommon & {
	Tag: "CONSTANT_Methodref"
}

export type ConstantPoolInterfaceMethodrefInfo = ConstantPoolRefCommon & {
	Tag: "CONSTANT_InterfaceMethodref"
}

export type ConstantPoolStringInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_String",
	String: ConstantPoolUtf8Info
}

export type ConstantPoolIntegerInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_Integer",
	Value: number
}

export type ConstantPoolFloatInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_Float",
	Value: number
}

export type ConstantPoolLongInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_Long",
	Low: number,
	High: number
}

export type ConstantPoolDoubleInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_Double",
	Value: number
}

export type ConstantPoolNameAndTypeInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_NameAndType",
	Name: ConstantPoolUtf8Info,
	Descriptor: ConstantPoolUtf8Info
}

export type ConstantPoolUtf8Info = ConstantPoolInfo & {
	Tag: "CONSTANT_Utf8",
	Value: string
}

export type ConstantPoolCommonDynamicInfo = {
	BootstrapMethodAttrIndex: number,
	NameAndType: ConstantPoolNameAndTypeInfo
}

export type ConstantPoolInvokeDynamicInfo = ConstantPoolInfo & ConstantPoolCommonDynamicInfo & {
	Tag: "CONSTANT_InvokeDynamic"
}

export type ConstantPoolMethodHandleInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_MethodHandle",
	Kind: number,
	Reference: ConstantPoolInfo
}

export type ConstantPoolMethodTypeInfo = ConstantPoolInfo & {
	Tag: "CONSTANT_MethodType",
	Descriptor: ConstantPoolUtf8Info
}

export type FieldInfoAccessFlag =
	| "ACC_PUBLIC"
	| "ACC_PRIVATE"
	| "ACC_PROTECTED"
	| "ACC_STATIC"
	| "ACC_FINAL"
	| "ACC_VOLATILE"
	| "ACC_TRANSIENT"
	| "ACC_SYNTHETIC"
	| "ACC_ENUM"

export type FieldInfo = {
	AccessFlags: Flags<FieldInfoAccessFlag>,
	Name: ConstantPoolUtf8Info,
	Descriptor: ConstantPoolUtf8Info,
	Attributes: { AttributeInfo }
}

export type MethodInfoAccessFlag =
	| "ACC_PUBLIC"
	| "ACC_PRIVATE"
	| "ACC_PROTECTED"
	| "ACC_STATIC"
	| "ACC_FINAL"
	| "ACC_SYNCHRONIZED"
	| "ACC_BRIDGE"
	| "ACC_VARARGS"
	| "ACC_NATIVE"
	| "ACC_ABSTRACT"
	| "ACC_STRICT"
	| "ACC_SYNTHETIC"

export type MethodInfo = {
	AccessFlags: Flags<MethodInfoAccessFlag>,
	Name: ConstantPoolUtf8Info,
	Descriptor: ConstantPoolUtf8Info,
	Attributes: { AttributeInfo }
}

export type AttributeInfo = {
	Name: ConstantPoolUtf8Info
}

export type ConstantValueAttribute = AttributeInfo & {
	ConstantValue: ConstantPoolInfo
}

export type CodeAttributeException = {
	StartPC: number,
	EndPC: number,
	HandlerPC: number,
	CatchType: ConstantPoolClassInfo?
}

export type CodeAttribute = AttributeInfo & {
	MaxStack: number,
	MaxLocals: number,
	Code: { BytecodeTypes.Instruction },
	CodeBuffer: buffer,
	ExceptionTable: { CodeAttributeException },
	Attributes: { AttributeInfo }
}

export type CodeAttributeNoVerify = AttributeInfo & {
	MaxStack: number,
	MaxLocals: number,
	CodeBuffer: buffer,
	ExceptionTable: { CodeAttributeException },
	Attributes: { AttributeInfo }
}

export type SignatureAttribute = AttributeInfo & {
	Signature: ConstantPoolUtf8Info
}

export type SourceFileAttribute = AttributeInfo & {
	SourceFile: ConstantPoolUtf8Info
}

export type LocalVariableTableAttributeVaraiable = {
	StartPC: number,
	Length: number,
	Name: ConstantPoolUtf8Info,
	Descriptor: ConstantPoolUtf8Info,
	Index: number
}

export type LocalVariableTableAttribute = AttributeInfo & {
	LocalVariableTable: { LocalVariableTableAttributeVaraiable }
}

export type LineNumberTableAttributeEntry = {
	StartPC: number,
	LineNumber: number
}

export type LineNumberTableAttribute = AttributeInfo & {
	LineNumberTable: { LineNumberTableAttributeEntry }
}

export type LocalVariableTypeTableAttributeLocalVariable = {
	StartPC: number,
	Length: number,
	Name: ConstantPoolUtf8Info,
	Signature: ConstantPoolUtf8Info,
	Index: number
}

type VerificationTypeInfoTag =
	| "ITEM_Top"
	| "ITEM_Integer"
	| "ITEM_Float"
	| "ITEM_Null"
	| "ITEM_UninitializedThis"
	| "ITEM_Object"
	| "ITEM_Uninitialized"
	| "ITEM_Long"
	| "ITEM_Double"

export type VerificationTypeInfo = {
	Tag: VerificationTypeInfoTag
}

export type VerificationTypeInfoObjectVariableInfo = VerificationTypeInfo & {
	Tag: "ITEM_Object",
	CPoolIndex: number
}

export type VerificationTypeInfoUninitializedVariableInfo = VerificationTypeInfo & {
	Tag: "ITEM_Uninitialized",
	Offset: number
}

type StackMapFrameType =
	| "SAME"
	| "SAME_LOCALS_1_STACK_ITEM"
	| "SAME_LOCALS_1_STACK_ITEM_EXTENDED"
	| "CHOP"
	| "SAME_FRAME_EXTENDED"
	| "APPEND"
	| "FULL_FRAME"

export type StackMapFrame = {
	Type: StackMapFrameType
}

export type StackMapFrameSame = StackMapFrame & {
	Type: "SAME"
}

export type StackMapFrameSameLocals1StackItemFrame = StackMapFrame & {
	Type: "SAME_LOCALS_1_STACK_ITEM",
	Stack: VerificationTypeInfo
}

export type StackMapFrameSameLocals1StackItemFrameExtended = StackMapFrame & {
	Type: "SAME_LOCALS_1_STACK_ITEM_EXTENDED",
	OffsetDelta: number,
	Stack: VerificationTypeInfo
}

export type StackMapFrameChopFrame = StackMapFrame & {
	Type: "CHOP",
	OffsetDelta: number
}

export type StackMapFrameSameFrameExtended = StackMapFrame & {
	Type: "SAME_FRAME_EXTENDED",
	OffsetDelta: number
}

export type StackMapFrameAppendFrame = StackMapFrame & {
	Type: "APPEND",
	OffsetDelta: number,
	Locals: { VerificationTypeInfo }
}

export type StackMapFrameFullFrame = StackMapFrame & {
	Type: "FULL_FRAME",
	OffsetDelta: number,
	Locals: { VerificationTypeInfo },
	Stack: { VerificationTypeInfo }
}

export type StackMapTableAttribute = AttributeInfo & {
	StackMapTable: { StackMapFrame }
}

export type NestedClassAccessFlag =
	| "ACC_PUBLIC"
	| "ACC_PRIVATE"
	| "ACC_PROTECTED"
	| "ACC_STATIC"
	| "ACC_FINAL"
	| "ACC_INTERFACE"
	| "ACC_ABSTRACT"
	| "ACC_SYNTHETIC"
	| "ACC_ANNOTATION"
	| "ACC_ENUM"

export type InnerClassesAttributeClass = {
	InnerClass: ConstantPoolClassInfo,
	OuterClass: ConstantPoolClassInfo?,
	InnerName: ConstantPoolUtf8Info,
	InnerAccessFlags: Flags<NestedClassAccessFlag>
}

export type InnerClassesAttribute = AttributeInfo & {
	Classes: { InnerClassesAttributeClass }
}

export type BootstrapMethodsAttributeBootstrapMethod = {
	BootstrapMethodRef: ConstantPoolMethodHandleInfo,
	BootstrapArguments: { ConstantPoolInfo }
}

export type BootstrapMethodsAttribute = AttributeInfo & {
	BootstrapMethods: { BootstrapMethodsAttributeBootstrapMethod }
}

export type ClassFile = CommonTypes.Subject & {
	SubjectKind: "ClassFile",
	Version: number, -- MAJOR(u2),MINOR(u2)
	ConstantPool: { ConstantPoolInfo },
	AccessFlags: Flags<ClassFileAccessFlag>,
	ThisClass: ConstantPoolClassInfo,
	SuperClass: ConstantPoolClassInfo?,
	Interfaces: { ConstantPoolClassInfo },
	Fields: { FieldInfo },
	Methods: { MethodInfo },
	Attributes: { AttributeInfo }
}

return nil