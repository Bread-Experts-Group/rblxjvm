const Types = require(script.Parent.Types)
const JVMDebug = require(script.Parent["JVM Debug"])
const ClassDecoder = require(script.Parent["Class Binary Decoder"])
const BufferWriter = require(script.Parent["Buffer Writer"])

export type JavaVirtualMachineField = {
	File: Types.FieldInfo,
	Class: JavaVirtualMachineClass,
	Value: any
}

export type JavaVirtualMachineObjectField = {
	File: Types.FieldInfo,
	Object: JavaVirtualMachineObject,
	Value: any
}

export type JavaVirtualMachineMethod = {
	File: Types.MethodInfo,
	Class: JavaVirtualMachineClass,
	Arguments: { JavaVirtualMachineClass },
	Return: JavaVirtualMachineClass,
	SignaturePolymorphic: boolean,
	Execute: (self: JavaVirtualMachineMethod, Frame: JavaVirtualMachineThreadFrame) -> ()
}

export type JavaVirtualMachineClass = {
	File: Types.ClassFile,
	JavaVirtualMachine: JavaVirtualMachine,
	Super: JavaVirtualMachineClass?,
	SuperInterfaces: { JavaVirtualMachineClass },
	DefiningLoader: JavaVirtualMachineObject?,
	Status: "DERIVATION" | "PREPARED" | "INITIALIZED" | "INITIALIZATION_ERROR",
	Fields: { [string]: JavaVirtualMachineField },
	GetField: (self: JavaVirtualMachineClass, Name: string, Descriptor: string) -> JavaVirtualMachineField?,
	Methods: { JavaVirtualMachineMethod },
	GetMethod: (self: JavaVirtualMachineClass, Name: string, Descriptor: string) -> JavaVirtualMachineMethod?,
	GetMethodOrJVMError: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Name: string, Descriptor: string) -> (JavaVirtualMachineMethod?, JavaVirtualMachineObject?),
	ConstantPool: { any },
	ResolveClass: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number, Initialize: boolean) -> (JavaVirtualMachineClass?, JavaVirtualMachineObject?),
	ResolveDynamic: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number) -> (JavaVirtualMachineThreadFrame?, JavaVirtualMachineObject?),
	ResolveMethodRef: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number) -> (JavaVirtualMachineMethod?, JavaVirtualMachineObject?),
	ResolveInterfaceMethodRef: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number) -> (JavaVirtualMachineMethod?, JavaVirtualMachineObject?),
	ResolveFieldRef: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number) -> (JavaVirtualMachineField?, JavaVirtualMachineObject?),
	ResolveLoadable: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Index: number) -> (any?, JavaVirtualMachineObject?),

	NewObjectUninitialized: (self: JavaVirtualMachineClass) -> JavaVirtualMachineObject,
	CreateArray: (self: JavaVirtualMachineClass, Thread: JavaVirtualMachineThread, Count: number) -> JavaVirtualMachineArrayObject,

	CreateDescriptor: (selF: JavaVirtualMachineClass) -> string,
	Type: "ARRAY" | "PRIMITIVE" | "CLASS"
}

export type JavaVirtualMachineArrayClass = JavaVirtualMachineClass & {
	ComponentClass: JavaVirtualMachineClass
}

export type JavaVirtualMachineObject = {
	Class: JavaVirtualMachineClass,
	Super: JavaVirtualMachineObject?,
	Fields: { [string]: JavaVirtualMachineObjectField },
	GetField: (self: JavaVirtualMachineObject, Name: string, Descriptor: string) -> JavaVirtualMachineObjectField,

	MonitoringThread: JavaVirtualMachineThread?,
	EntryCount: number
}

export type JavaVirtualMachineClassObject = JavaVirtualMachineObject & {
	Represents: JavaVirtualMachineClass
}

export type JavaVirtualMachineMethodHandle = JavaVirtualMachineObject & {
	Invoke: (Frame: JavaVirtualMachineThreadFrame, Parameters: { JavaVirtualMachineObject }) -> ()
}

export type JavaVirtualMachineLambdaObject = JavaVirtualMachineObject & {
	ConstructedArguments: { JavaVirtualMachineObject }
}

export type JavaVirtualMachineThreadObject = JavaVirtualMachineObject & {
	Thread: JavaVirtualMachineThread
}

export type JavaVirtualMachineArrayObject = JavaVirtualMachineObject & {
	Class: JavaVirtualMachineArrayClass,
	ElementCapacity: number
}

export type JavaVirtualMachineArrayObjectBuffer = JavaVirtualMachineArrayObject & {
	Data: buffer
}

export type JavaVirtualMachineArrayObjectTable = JavaVirtualMachineArrayObject & {
	Data: { JavaVirtualMachineObject }
}

export type MethodTypes = JavaVirtualMachineArrayObject | JavaVirtualMachineObject | number

export type ReclaimableIndexedTable<T> = {
	Indices: { T },
	Values: { [T]: number }
}

export type MonitorableEvents =
	| "SINGLE_STEP"
	| "BREAKPOINT"
	| "FRAME_POP"
	| "EXCEPTION"
	| "USER_DEFINED"
	| "THREAD_START"
	| "THREAD_DEATH"
	| "CLASS_PREPARE"
	| "CLASS_UNLOAD"
	| "CLASS_LOAD"
	| "FIELD_ACCESS"
	| "FIELD_MODIFICATION"
	| "EXCEPTION_CATCH"
	| "METHOD_ENTRY"
	| "METHOD_EXIT"
	| "METHOD_EXIT_WITH_RETURN_VALUE"
	| "MONITOR_CONTENDED_ENTER"
	| "MONITOR_CONTENDED_ENTERED"
	| "MONITOR_WAIT"
	| "MONITOR_WAITED"
	| "VM_START"
	| "VM_DEATH"

export type SuspendPolicy = "NONE" | "EVENT_THREAD" | "ALL"

type EventModifierKind =
	| "Count"
	| "Conditional"
	| "ThreadOnly"
	| "ClassOnly"
	| "ClassMatch"
	| "ClassExclude"
	| "LocationOnly"
	| "ExceptionOnly"
	| "FieldOnly"
	| "Step"
	| "InstanceOnly"
	| "SourceNameMatch"
	| "PlatformThreadsOnly"
	
export type JDWPKind = "CLASS" | "INTERFACE" | "ARRAY"

export type EventModifier = {
	Kind: EventModifierKind
}

export type EventModifierClassMatch = EventModifier & {
	Kind: "ClassMatch",
	ClassPattern: string
}

export type JDWPLocation = {
	Kind: JDWPKind,
	Class: JavaVirtualMachineClass,
	Method: JavaVirtualMachineMethod,
	Location: number
}

export type EventModifierLocationOnly = EventModifier & {
	Kind: "LocationOnly",
	Location: JDWPLocation
}

export type EventMonitor = {
	SuspendPolicy: SuspendPolicy,
	Modifiers: { EventModifier }
}

export type JavaVirtualMachineDebugging = {
	Server: JVMDebug.DebugServer,
	
	WriteJDWPString: (Writer: BufferWriter.BufferWriter, String: string) -> (),
	WriteJDWPLocation: (self: JavaVirtualMachineDebugging, Writer: BufferWriter.BufferWriter, Class: JavaVirtualMachineClass, Method: JavaVirtualMachineMethod, Index: number) -> (),
	
	ParentlessThreadGroups: { JavaVirtualMachineObject },
	IDs: {
		Objects: ReclaimableIndexedTable<JavaVirtualMachineObject>,
		ReferenceTypes: ReclaimableIndexedTable<JavaVirtualMachineClass>,
		Methods: ReclaimableIndexedTable<JavaVirtualMachineMethod>,
		Fields: ReclaimableIndexedTable<Types.FieldInfo>,
		Frames: ReclaimableIndexedTable<JavaVirtualMachineThreadFrame>,
		Requests: ReclaimableIndexedTable<EventMonitor>,
	},
	Monitor: { [MonitorableEvents]: { [EventMonitor]: boolean } }
}

export type JavaVirtualMachine = {
	BootstrapClassFileSource: (Name: string) -> Types.ClassFile? | ClassDecoder.DecodingError,
	CreateThread: (self: JavaVirtualMachine) -> JavaVirtualMachineThread,
	GetClass: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread?, Name: string, Loader: JavaVirtualMachineObject?) -> (JavaVirtualMachineClass?, JavaVirtualMachineObject?),
	SkeletonClass: (self: JavaVirtualMachine, File: Types.ClassFile) -> JavaVirtualMachineClass,
	DeriveClass: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread?, Name: string, Loader: JavaVirtualMachineObject?) -> (JavaVirtualMachineClass?, JavaVirtualMachineObject?),
	DeriveClassSkeleton: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread?, Class: JavaVirtualMachineClass, Loader: JavaVirtualMachineObject?) -> (JavaVirtualMachineClass?, JavaVirtualMachineObject?),
	InitializeClass: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread, Class: JavaVirtualMachineClass) -> JavaVirtualMachineObject?,
	GetClassObject: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread, Class: JavaVirtualMachineClass) -> (JavaVirtualMachineClassObject?, JavaVirtualMachineObject?),
	CreateString: (self: JavaVirtualMachine, Thread: JavaVirtualMachineThread, String: string) -> (JavaVirtualMachineObject?, JavaVirtualMachineObject?),
	MethodArea: {
		ClassLoaders: { [JavaVirtualMachineObject | "BOOTSTRAP"]: { [string]: JavaVirtualMachineClass } },
		ClassObjects: { [JavaVirtualMachineClass]: JavaVirtualMachineClassObject }
	},

	PrimitiveBOOLEAN: JavaVirtualMachineClass,
	PrimitiveBYTE: JavaVirtualMachineClass,
	PrimitiveCHAR: JavaVirtualMachineClass,
	PrimitiveSHORT: JavaVirtualMachineClass,
	PrimitiveINT: JavaVirtualMachineClass,
	PrimitiveFLOAT: JavaVirtualMachineClass,
	PrimitiveLONG: JavaVirtualMachineClass,
	PrimitiveDOUBLE: JavaVirtualMachineClass,
	PrimitiveVOID: JavaVirtualMachineClass,
	
	Debugging: JavaVirtualMachineDebugging?,
	Threads: { [JavaVirtualMachineThread]: boolean }
}

export type JavaVirtualMachineThreadFrame = {
	Kind: "NATIVE" | "JVM",
	LocalVariables: { MethodTypes },
	Thread: JavaVirtualMachineThread,
	Method: JavaVirtualMachineMethod,
	Return: MethodTypes?,
	Exception: JavaVirtualMachineObject?
}

export type JavaVirtualMachineThreadFrameJVM = JavaVirtualMachineThreadFrame & {
	Stack: { MethodTypes },
	Status: "NOT STARTED" | "IN PROGRESS" | "COMPLETE",

	Code: Types.CodeAttribute,

	BCI: number,
	IndexToBCI: { number },
	BCIToIndex: { number }
}

export type JavaVirtualMachineThread = {
	JavaVirtualMachine: JavaVirtualMachine,
	BackingThread: JavaVirtualMachineThreadObject,
	BackingRoutine: thread,
	Frames: { JavaVirtualMachineThreadFrame },
	CreateFrame: (self: JavaVirtualMachineThread, Method: JavaVirtualMachineMethod, Parameters: { MethodTypes }) -> JavaVirtualMachineThreadFrame,
	Execute: (self: JavaVirtualMachineThread) -> JavaVirtualMachineThreadFrame,

	Suspended: number
}

return nil