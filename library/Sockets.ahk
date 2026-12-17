UpdateClientStatus(Status)
{
	global

	if !IsObject(SocketClient)
		Return

	if SocketClient.GetLastError() = 0
	{
		CurrentStatus := Status
		try
		{
			SocketClient.SetIdentity("0")
			SocketClient.SetStatus(Status)
			AltRole := IniRead("config.ini", "settings", "AltRole", "Fuzzy 1"), (AltRole = "" && AltRole := "Fuzzy 1")
			SocketClient.SendMessage(Map())
		}
	}
}

SetNetworkStatus(LogLevel, str) {
	global MainGui
	UpdateClientStatus(str)

	if !IsSet(MainGui) || !IsObject(MainGui)
		Return

	MainGui["NetworkStatus"].Text := LogLevel ": " str
}

Class Client extends Socket.Client {
	onREAD(err) {
		if !this.isConnected 
			return "no socket connection"

		this.text := this.RecvText()
		try {
			this.TextObj := JSON.parse(this.text)
		} catch Error as e {
			return
		}
		this.HandleMessage(this.TextObj)
	}
	onCLOSE(err) {
		this.isConnected := 0
	}

	RegisterFunc(action, funcObj) {
		if Type(funcObj) != "Func"
			throw Error("Registered handler must be a Func object")

		if funcObj.MinParams < 1
			throw Error("Handler must accept at least one parameter (the message object)")

		return this.handler.Register(action, funcObj)
	}

	UnRegisterFunc(action, funcObj) {
		return this.handler.Unregister(action, funcObj)
	}

	HandleMessage(obj) {
		if !obj.Has("data")
			return false

		if obj["action"] = "use_buff"
			HandleBuff(obj)

		else
			SocketClient.SetIdentity("0"), SocketClient.SetStatus(CurrentStatus), SocketClient.SendMessage(Map())
	}

	ConnectedIds() {
		this.SendMessage(Map("action", "getConnectedIdentities"))
		this.text := this.RecvText()
		try {
			this.TextObj := JSON.parse(this.text)
		} 
		return this.text
	}

	SetIdentity(id) {
		this.identity := id ? id : A_ComputerName ":" A_UserName
	}
	SetStatus(status) {
		this.status := status
	}

	SendMessage(obj) {
		if Type(obj) != "Map"
			throw Error("SendMessage expected a Map but got: " Type(obj))
		if !this.isConnected 
			return "no socket connection"
		
		msg := Map()
		for k, v in obj
			msg[k] := v

		msg["identity"] := this.identity
		msg["status"] := this.status
		msg["role"] := AltRole

		msgText := JSON.stringify(msg)
		;MsgBox(msgText)
		return this.SendText(msgText)
	}
}

class MessageHandler {
    static Handlers := Map()
    
	static HandleCall(cli, action) {
		try 
			return this.Handlers[action].Call(cli)
	}
    static Register(action, funcObj) {
        this.Handlers[action] := funcObj
    }

    static Unregister(action) {
        this.Handlers.Delete(action)
    }
}

/************************************************************************
 * @description: JSON格式字符串序列化和反序列化, 修改自[HotKeyIt/Yaml](https://github.com/HotKeyIt/Yaml)
 * 增加了对true/false/null类型的支持, 保留了数值的类型
 * @author thqby, HotKeyIt
 * @date 2024/02/24
 * @version 1.0.7
 ***********************************************************************/

class JSON {
	static null := ComValue(1, 0), true := ComValue(0xB, 1), false := ComValue(0xB, 0)

	/**
	 * Converts a AutoHotkey Object Notation JSON string into an object.
	 * @param text A valid JSON string.
	 * @param keepbooltype convert true/false/null to JSON.true / JSON.false / JSON.null where it's true, otherwise 1 / 0 / ''
	 * @param as_map object literals are converted to map, otherwise to object
	 */
	static parse(text, keepbooltype := false, as_map := true) {
		keepbooltype ? (_true := this.true, _false := this.false, _null := this.null) : (_true := true, _false := false, _null := "")
		as_map ? (map_set := (maptype := Map).Prototype.Set) : (map_set := (obj, key, val) => obj.%key% := val, maptype := Object)
		NQ := "", LF := "", LP := 0, P := "", R := "", text := LTrim(text, " `t`r`n")
		if !text || !InStr('{[', SubStr(text, 1, 1))
			throw Error("Malformed JSON - unrecognized character.", 0, SubStr(text, 1, 1))
		D := [C := (A := InStr(text, "[") = 1) ? [] : maptype()], text := LTrim(SubStr(text, 2), " `t`r`n"), L := 1, N := 0, V := K := "", J := C, !(Q := InStr(text, '"') != 1) ? text := SubStr(text, 2) : ""
		Loop Parse text, '"' {
			Q := NQ ? 1 : !Q
			NQ := Q && RegExMatch(A_LoopField, '(^|[^\\])(\\\\)*\\$')
			if !Q {
				if (t := Trim(A_LoopField, " `t`r`n")) = "," || (t = ":" && V := 1)
					continue
				else if t && (InStr("{[]},:", SubStr(t, 1, 1)) || A && RegExMatch(t, "m)^(null|false|true|-?\d+(\.\d*(e[-+]\d+)?)?)\s*[,}\]\r\n]")) {
					Loop Parse t {
						if N && N--
							continue
						if InStr("`n`r `t", A_LoopField)
							continue
						else if InStr("{[", A_LoopField) {
							if !A && !V
								throw Error("Malformed JSON - missing key.", 0, t)
							C := A_LoopField = "[" ? [] : maptype(), A ? D[L].Push(C) : map_set(D[L], K, C), D.Has(++L) ? D[L] := C : D.Push(C), V := "", A := Type(C) = "Array"
							continue
						} else if InStr("]}", A_LoopField) {
							if !A && V
								throw Error("Malformed JSON - missing value.", 0, t)
							else if L = 0
								throw Error("Malformed JSON - to many closing brackets.", 0, t)
							else C := --L = 0 ? "" : D[L], A := Type(C) = "Array"
						} else if !(InStr(" `t`r,", A_LoopField) || (A_LoopField = ":" && V := 1)) {
							if RegExMatch(SubStr(t, A_Index), "m)^(null|false|true|-?\d+(\.\d*(e[-+]\d+)?)?)\s*[,}\]\r\n]", &R) && (N := R.Len(0) - 2, R := R.1, 1) {
								if A
									C.Push(R = "null" ? _null : R = "true" ? _true : R = "false" ? _false : IsNumber(R) ? R + 0 : R)
								else if V
									map_set(C, K, R = "null" ? _null : R = "true" ? _true : R = "false" ? _false : IsNumber(R) ? R + 0 : R), K := V := ""
								else throw Error("Malformed JSON - missing key.", 0, t)
							} else {
								; Added support for comments without '"'
								if A_LoopField == '/' {
									nt := SubStr(t, A_Index + 1, 1), N := 0
									if nt == '/' {
										if nt := InStr(t, '`n', , A_Index + 2)
											N := nt - A_Index - 1
									} else if nt == '*' {
										if nt := InStr(t, '*/', , A_Index + 2)
											N := nt + 1 - A_Index
									} else nt := 0
									if N
										continue
								}
								throw Error("Malformed JSON - unrecognized character.", 0, A_LoopField " in " t)
							}
						}
					}
				} else if A || InStr(t, ':') > 1
					throw Error("Malformed JSON - unrecognized character.", 0, SubStr(t, 1, 1) " in " t)
			} else if NQ && (P .= A_LoopField '"', 1)
				continue
			else if A
				LF := P A_LoopField, C.Push(InStr(LF, "\") ? UC(LF) : LF), P := ""
			else if V
				LF := P A_LoopField, map_set(C, K, InStr(LF, "\") ? UC(LF) : LF), K := V := P := ""
			else
				LF := P A_LoopField, K := InStr(LF, "\") ? UC(LF) : LF, P := ""
		}
		return J
		UC(S, e := 1) {
			static m := Map('"', '"', "a", "`a", "b", "`b", "t", "`t", "n", "`n", "v", "`v", "f", "`f", "r", "`r")
			local v := ""
			Loop Parse S, "\"
				if !((e := !e) && A_LoopField = "" ? v .= "\" : !e ? (v .= A_LoopField, 1) : 0)
					v .= (t := m.Get(SubStr(A_LoopField, 1, 1), 0)) ? t SubStr(A_LoopField, 2) :
						(t := RegExMatch(A_LoopField, "i)^(u[\da-f]{4}|x[\da-f]{2})\K")) ?
							Chr("0x" SubStr(A_LoopField, 2, t - 2)) SubStr(A_LoopField, t) : "\" A_LoopField,
							e := A_LoopField = "" ? e : !e
			return v
		}
	}

	/**
	 * Converts a AutoHotkey Array/Map/Object to a Object Notation JSON string.
	 * @param obj A AutoHotkey value, usually an object or array or map, to be converted.
	 * @param expandlevel The level of JSON string need to expand, by default expand all.
	 * @param space Adds indentation, white space, and line break characters to the return-value JSON text to make it easier to read.
	 */
	static stringify(obj, expandlevel := unset, space := "  ") {
		expandlevel := IsSet(expandlevel) ? Abs(expandlevel) : 10000000
		return Trim(CO(obj, expandlevel))
		CO(O, J := 0, R := 0, Q := 0) {
			static M1 := "{", M2 := "}", S1 := "[", S2 := "]", N := "`n", C := ",", S := "- ", E := "", K := ":"
			if (OT := Type(O)) = "Array" {
				D := !R ? S1 : ""
				for key, value in O {
					F := (VT := Type(value)) = "Array" ? "S" : InStr("Map,Object", VT) ? "M" : E
					Z := VT = "Array" && value.Length = 0 ? "[]" : ((VT = "Map" && value.count = 0) || (VT = "Object" && ObjOwnPropCount(value) = 0)) ? "{}" : ""
					D .= (J > R ? "`n" CL(R + 2) : "") (F ? (%F%1 (Z ? "" : CO(value, J, R + 1, F)) %F%2) : ES(value)) (OT = "Array" && O.Length = A_Index ? E : C)
				}
			} else {
				D := !R ? M1 : ""
				for key, value in (OT := Type(O)) = "Map" ? (Y := 1, O) : (Y := 0, O.OwnProps()) {
					F := (VT := Type(value)) = "Array" ? "S" : InStr("Map,Object", VT) ? "M" : E
					Z := VT = "Array" && value.Length = 0 ? "[]" : ((VT = "Map" && value.count = 0) || (VT = "Object" && ObjOwnPropCount(value) = 0)) ? "{}" : ""
					D .= (J > R ? "`n" CL(R + 2) : "") (Q = "S" && A_Index = 1 ? M1 : E) ES(key) K (F ? (%F%1 (Z ? "" : CO(value, J, R + 1, F)) %F%2) : ES(value)) (Q = "S" && A_Index = (Y ? O.count : ObjOwnPropCount(O)) ? M2 : E) (J != 0 || R ? (A_Index = (Y ? O.count : ObjOwnPropCount(O)) ? E : C) : E)
					if J = 0 && !R
						D .= (A_Index < (Y ? O.count : ObjOwnPropCount(O)) ? C : E)
				}
			}
			if J > R
				D .= "`n" CL(R + 1)
			if R = 0
				D := RegExReplace(D, "^\R+") (OT = "Array" ? S2 : M2)
			return D
		}
		ES(S) {
			switch Type(S) {
				case "Float":
					if (v := '', d := InStr(S, 'e'))
						v := SubStr(S, d), S := SubStr(S, 1, d - 1)
					if ((StrLen(S) > 17) && (d := RegExMatch(S, "(99999+|00000+)\d{0,3}$")))
						S := Round(S, Max(1, d - InStr(S, ".") - 1))
					return S v
				case "Integer":
					return S
				case "String":
					S := StrReplace(S, "\", "\\")
					S := StrReplace(S, "`t", "\t")
					S := StrReplace(S, "`r", "\r")
					S := StrReplace(S, "`n", "\n")
					S := StrReplace(S, "`b", "\b")
					S := StrReplace(S, "`f", "\f")
					S := StrReplace(S, "`v", "\v")
					S := StrReplace(S, '"', '\"')
					return '"' S '"'
				default:
					return S == this.true ? "true" : S == this.false ? "false" : "null"
			}
		}
		CL(i) {
			Loop (s := "", space ? i - 1 : 0)
				s .= space
			return s
		}
	}
}
/************************************************************************
 * @description simple implementation of a socket Server and Client.
 * @author thqby
 * @date 2025/05/29
 * @version 1.0.8
 ***********************************************************************/

/**
 * Contains two base classes, `Socket.Server` and `Socket.Client`,
 * and handles asynchronous messages by implementing the `on%EventName%(err)` method of the class.
 * If none of these methods are implemented, it will be synchronous mode.
 */
class Socket {
	; sock type
	static TYPE := { STREAM: 1, DGRAM: 2, RAW: 3, RDM: 4, SEQPACKET: 5 }
	; address family
	static AF := { UNSPEC: 0, UNIX: 1, INET: 2, IPX: 6, APPLETALK: 16, NETBIOS: 17, INET6: 23, IRDA: 26, BTH: 32 }
	; sock protocol
	static IPPROTO := { ICMP: 1, IGMP: 2, RFCOMM: 3, TCP: 6, UDP: 17, ICMPV6: 58, RM: 113 }
	; flags of send/recv
	static MSG := { OOB: 1, PEEK: 2, DONTROUTE: 4, WAITALL: 8, INTERRUPT: 0x10, PUSH_IMMEDIATE: 0x20, PARTIAL: 0x8000 }
	static __New() {
		#DllLoad ws2_32.dll
		if this != Socket
			throw Error('Invalid base class')
		if err := DllCall('ws2_32\WSAStartup', 'ushort', 0x0202, 'ptr', WSAData := Buffer(408, 0))
			throw OSError(err)
		if NumGet(WSAData, 2, 'ushort') != 0x0202
			throw Error('Winsock version 2.2 not available')
		this.DefineProp('__Delete', { call: (*) => DllCall('ws2_32\WSACleanup') })
		proto := this.base.Prototype
		for k, v in { addr: '', Ptr: -1 }.OwnProps()
			proto.DefineProp(k, { value: v })
		for , k in this.Events := Map(1, 'Read', 4, 'OOB', 8, 'Accept', 16, 'Connect', 32, 'Close', 64, 'QOS')
			proto.DefineProp(k := 'On' k, { set: get_setter(k) })
		static get_setter(name) {
			return (self, value) => (self.DefineProp(name, { call: value }), self.UpdateMonitoring())
		}
	}
	static GetLastError() => DllCall('ws2_32\WSAGetLastError')

	class AddrInfo {
		static Prototype.size := 48
		static Call(host, port := 0, family := 0) {
			if family !== 1 {
				if family
					NumPut('int', family, hints := Buffer(48, 0), 4)
				else hints := 0
				if err := DllCall('ws2_32\GetAddrInfoW', 'str', host, 'str', String(port), 'ptr', hints, 'ptr*', &addr := 0)
					throw OSError(err, -1)
				return { base: this.Prototype, ptr: addr, __Delete: this => DllCall('ws2_32\FreeAddrInfoW', 'ptr', this) }
			}
			; struct sockaddr_un used to connect to AF_UNIX socket
			NumPut('ushort', 1, buf := Buffer(158, 0), 48), StrPut(host, buf.Ptr + 50, 'cp0')
			NumPut('int', 0, 'int', 1, 'int', 0, 'int', 0, 'uptr', 110, 'ptr', 0, 'ptr', buf.Ptr + 48, buf)
			return { base: this.Prototype, buf: buf, ptr: buf.Ptr }
		}
		flags => NumGet(this, 'int')
		family => NumGet(this, 4, 'int')
		socktype => NumGet(this, 8, 'int')
		protocol => NumGet(this, 12, 'int')
		addrlen => NumGet(this, 16, 'uptr')
		canonname => StrGet(NumGet(this, 16 + A_PtrSize, 'ptr') || StrPtr(''))
		addr => NumGet(this, 16 + 2 * A_PtrSize, 'ptr')
		next => (p := NumGet(this, 16 + 3 * A_PtrSize, 'ptr')) && ({ base: this.Base, ptr: p })
		addrstr => (this.family = 1 ? StrGet(this.addr + 2, 'cp0') : !DllCall('ws2_32\WSAAddressToStringW', 'ptr', this.addr, 'uint', this.addrlen, 'ptr', 0, 'ptr', b := Buffer(s := 2048), 'uint*', &s) && StrGet(b))
	}

	class base {
		__New(family, socktype, protocol) {
			if this.Ptr != -1
				this.__Delete()
			if -1 == this.Ptr := DllCall('ws2_32\socket', 'int', family, 'int', socktype, 'int', protocol, 'ptr')
				throw OSError(Socket.GetLastError())
		}
		__Delete() => this.Close()
		Close() {
			if this.Ptr == -1
				return
			this.UpdateMonitoring(-1)
			DllCall('ws2_32\closesocket', 'ptr', this)
			this.Ptr := -1
		}

		_send(addrInfo, buf, size?) => DllCall('ws2_32\sendto', 'ptr', this, 'ptr', buf, 'int', size ?? buf.Size, 'int', 0, 'ptr', addrInfo.addr, 'int', addrInfo.addrlen)
		Send(addrInfo, buf, size?) {
			if 0 > sz := this._send(addrInfo, buf, size?)
				throw OSError(Socket.GetLastError())
			return sz
		}
		_recv(buf, size?, flags := 0, from := 0, &len?) {
			if 0 > sz := DllCall('ws2_32\recvfrom', 'ptr', this, 'ptr', buf, 'int', size ?? buf.Size, 'int', flags,
				'ptr', from, from ? 'int*' : 'ptr', from ? &len : 0)
				throw OSError(Socket.GetLastError())
			return sz
		}

		GetLastError() => DllCall('ws2_32\WSAGetLastError')

		; Gets the current message size of the receive buffer.
		MsgSize(timeout := 0) {
			r := ObjHasOwnProp(this, '_async_select') || (timeout || timeout := 0xffffffff) && ioctl(this, 0x8004667E, 1)
			argp := &size := 0, timeout += A_TickCount
			loop
				ioctl(this, 0x4004667F, argp)
			until size || A_TickCount >= timeout || isClosed(this) || Sleep(10)
			(r) || ioctl(this, 0x8004667E, 0)
			return size
			ioctl(this, cmd, arg) => DllCall('ws2_32\ioctlsocket', 'ptr', this, 'uint', cmd, 'uint*', arg)
			isClosed(this) => DllCall('ws2_32\recv', 'ptr', this, 'int*', 0, 'int', 1, 'int', 2) <= 0
				&& Socket.GetLastError() !== 10035
		}

		; Choose to receive the corresponding event according to the implemented method.
		UpdateMonitoring(start := true) {
			static WM_SOCKET := DllCall('RegisterWindowMessage', 'str', 'WM_AHK_SOCKET', 'uint')
			static mapget := Map.Prototype.Get, sockets_table := Map()
			static FIONBIO := 0x8004667E, id_to_event := Socket.DeleteProp('Events')
			if start > flags := 0
				for v, k in id_to_event
					if this.HasMethod('on' k)
						flags |= v
			if flags {
				if !sockets_table.Count
					OnMessage(WM_SOCKET, On_WM_SOCKET, 255)
				sockets_table[this.Ptr] := ObjPtr(this)
				this.DefineProp('_async_select', { call: _async_select })
				this._define_async_methods(), _async_select(this, flags, 0)
				return
			}
			if ObjHasOwnProp(this, '_async_select')
				this.DefineProp('_async_select', { call: (*) => 0 })
			_async_select(this, 0, 0)
			try sockets_table.Delete(this.Ptr), !sockets_table.Count && OnMessage(WM_SOCKET, On_WM_SOCKET, 0)
			(start > -1) && DllCall('ws2_32\ioctlsocket', 'ptr', this, 'int', FIONBIO, 'uint*', 0)
			_async_select(this, _flags, mode := 1) {
				if mode && flags == _flags := mode > 0 ? flags | _flags : flags & ~_flags
					return
				if DllCall('ws2_32\WSAAsyncSelect', 'ptr', this, 'ptr', A_ScriptHwnd,
					'uint', WM_SOCKET, 'uint', flags := _flags)
					throw OSError(Socket.GetLastError())
			}
			static On_WM_SOCKET(wp, lp, *) {
				if !sk := mapget(sockets_table, wp, 0)
					return
				sk := ObjFromPtrAddRef(sk), ev := lp & 0xffff, err := (lp >> 16) & 0xffff
				switch ev {
					case 1: sk._async_select(1, -1), sk.OnRead(err), sk._async_select(1)
					case 2: sk.OnWrite(err)
					default: sk.On%id_to_event[ev]%(err)
				}
				return 0
			}
		}

		/** @internal */
		OnWrite(err) {
			queue := this._queue, index := queue.index
			while ++index <= queue.Length {
				if 0 > this._send((params := queue.Delete(index))*) {
					queue[index] := params, err := Socket.GetLastError()
					break
				}
			}
			if --index && index >= queue.Length >> 1
				queue.RemoveAt(1, index), queue.index := 0
			else queue.index := index
			if err && err !== 10035
				throw OSError(err)
		}
		_define_async_methods() => 0
		_define_methods(methods*) {
			for m in methods
				this.DefineProp(m.Name, { call: m })
		}
	}

	class Client extends Socket.base {
		static Prototype.isConnected := 1
		/**
		 * Create a socket client to connect to the specified server.
		 * @param {String} host The name of host, if port is unset, the value should be the path of pipe or file.
		 * @param {Number} port Listen to the specified port, and if it is unset, listen to the pipe or file.
		 * @param {Socket.TYPE} socktype The type of socket.
		 * @param {Socket.IPPROTO} protocol The protocol of socket.
		 * @example <caption>https://github.com/thqby/ahk2_lib/issues/27</caption>
		 */
		__New(host, port?, socktype := Socket.TYPE.STREAM, protocol := 0) {
			this.addrinfo := host is Socket.AddrInfo ? host : Socket.AddrInfo(host, port?, !IsSet(port))
			last_family := -1, err := ai := 0
			loop {
				if !connect(this, A_Index > 1) || err == 10035
					return this.DefineProp('ReConnect', { call: connect })
			} until !ai
			throw OSError(err, -1)
			connect(this, next := false) {
				this.isConnected := 0
				if !ai := !next ? (last_family := -1, this.addrinfo) : ai && ai.next
					return 10061
				if ai.family == 1 && SubStr(ai.addrstr, 1, 9) = '\\.\pipe\'
					token := {
						ptr: DllCall('CreateNamedPipeW', 'str', ai.addrstr, 'uint', 1, 'uint', 4, 'uint', 1, 'uint', 0, 'uint', 0, 'uint', 0, 'ptr', 0, 'ptr'),
						__Delete: this => DllCall('CloseHandle', 'ptr', this)
					}
				if last_family != ai.family && this.Ptr != -1
					this.__Delete()
				if this.Ptr == -1 {
					if -1 == this.Ptr := DllCall('ws2_32\socket', 'int', ai.family, 'int', socktype, 'int', protocol, 'ptr')
						return err := Socket.GetLastError()
					last_family := ai.family
				}
				this.addr := ai.addrstr, this.HasMethod('onConnect') && this.UpdateMonitoring()
				if !DllCall('ws2_32\connect', 'ptr', this, 'ptr', ai.addr, 'uint', ai.addrlen)
					return (this.UpdateMonitoring(), this.isConnected := 1, err := 0)
				return err := Socket.GetLastError()
			}
		}

		_OnConnect(err) {
			if !err
				this.isConnected := 1
			else if err == 10061 && (err := this.ReConnect(true)) == 10035
				return
			else throw OSError(err)
		}

		_define_async_methods() {
			if ObjHasOwnProp(this, 'Send')
				return
			(this._queue := []).index := 0
			this._define_methods(Send)
			Send(this, buf, size?) {
				if !(queue := this._queue).Length {
					if 0 > sz := DllCall('ws2_32\send', 'ptr', this, 'ptr', buf, 'int', size ?? buf.Size, 'int', 0) {
						if 10035 !== err := Socket.GetLastError()
							throw OSError(err)
						this._async_select(2)
					} else return sz
				}
				queue.Push([buf, size?])
				return 0
			}
		}

		; When it is a client, it is used to reconnect after disconnecting from the server.
		ReConnect(next := false) => 10061

		_send(buf, size?) => DllCall('ws2_32\send', 'ptr', this, 'ptr', buf, 'int', size ?? buf.Size, 'int', 0)
		/**
		 * Sends data on a connected socket.
		 * @param {Buffer|Integer} buf The data to be transmitted.
		 * @param {Integer} size The size of data. When asynchronous transmission is not completed
		 * and this parameter is specified, a copy of the data will be created.
		 * @returns {Integer} The total number of bytes sent.
		 * Returns 0 when asynchronous sending is not completed.
		 */
		Send(buf, size?) {
			if 0 > sz := this._send(buf, size?)
				throw OSError(Socket.GetLastError())
			return sz
		}

		SendText(text, encoding := 'utf-8') {
			StrPut(text, buf := Buffer(StrPut(text, encoding) - (encoding = 'utf-16' || encoding = 'cp1200' ? 2 : 1)), encoding)
			return this.Send(buf)
		}

		/**
		 * @param {Socket.MSG} flags A set of flags that specify the way in which the call is made.
		 * This parameter is constructed by using the bitwise OR operator with any of the following values.
		 * - OOB — Processes Out Of Band (OOB) data.
		 * - PEEK — Peeks at the incoming data. The data is copied into the buffer, but is not removed from the input queue.
		 * - WAITALL
		 */
		_recv(buf, size?, flags := 0) {
			if 0 > sz := DllCall('ws2_32\recv', 'ptr', this, 'ptr', buf, 'int', size ?? buf.Size, 'int', flags)
				throw OSError(Socket.GetLastError())
			return sz
		}

		Recv(timeout := 0, flags := 0) {
			if !size := this.MsgSize(timeout)
				return 0
			this._recv(buf := Buffer(size), size, flags)
			return buf
		}

		RecvText(encoding := 'utf-8', timeout := 0, flags := 0) {
			if buf := this.Recv(timeout, flags)
				return StrGet(buf, encoding)
			return ''
		}

		/**
		 * Start SSL/TLS handshake, establish a secure connection.
		 * @param {TLSAuth} tls
		 */
		StartTLS(tls) => tls.wrapSocket(this)
	}

	class Server extends Socket.base {
		/**
		 * Create a socket server to listen to the specified port or local file.
		 * @param {Integer} port Listen to the specified port, and if it is unset, listen to the pipe or file.
		 * @param {String} host The name of host, if port is unset, the value should be the path of pipe or file.
		 * @param {Socket.TYPE} socktype The type of socket.
		 * @param {Socket.IPPROTO} protocol The protocol of socket.
		 * @param {Integer} backlog The maximum length of the queue of pending connections.
		 * @example <caption>https://github.com/thqby/ahk2_lib/issues/27</caption>
		 */
		__New(port?, host := '0.0.0.0', socktype := Socket.TYPE.STREAM, protocol := 0, backlog := 4) {
			this.handler := MessageHandler()
			this.clients := Map()
			_ := ai := Socket.AddrInfo(host, port?, !IsSet(port)), ptr := last_family := -1
			if ai.family == 1
				this.file := make_del_token(ai.addrstr)
			loop {
				if last_family != ai.family {
					(ptr != -1) && (DllCall('ws2_32\closesocket', 'ptr', ptr), this.Ptr := -1)
					if -1 == (ptr := DllCall('ws2_32\socket', 'int', ai.family, 'int', socktype, 'int', protocol, 'ptr'))
						continue
					last_family := ai.family, this.Ptr := ptr
				}
				if !DllCall('ws2_32\bind', 'ptr', ptr, 'ptr', ai.addr, 'uint', ai.addrlen, 'int')
					&& !DllCall('ws2_32\listen', 'ptr', ptr, 'int', backlog)
					return (this.addr := ai.addrstr, this.UpdateMonitoring(), 0)
			} until !ai := ai.next
			throw OSError(Socket.GetLastError(), -1)
			make_del_token(file) {
				if SubStr(file, 1, 9) = '\\.\pipe\'
					token := {
						ptr: DllCall('CreateNamedPipeW', 'str', file, 'uint', 1, 'uint', 4, 'uint', backlog, 'uint', 0, 'uint', 0, 'uint', 0, 'ptr', 0, 'ptr'),
						__Delete: this => DllCall('CloseHandle', 'ptr', this)
					}
				else
					token := { file: file, __Delete: this => FileExist(this.file) && FileDelete(this.File) }, token.__Delete()
				return token
			}
		}

		_accept(&addr?) {
			if -1 == (ptr := DllCall('ws2_32\accept', 'ptr', this, 'ptr', addr := Buffer(addrlen := 128, 0), 'int*', &addrlen, 'ptr'))
				throw OSError(Socket.GetLastError())
			if NumGet(addr, 'ushort') != 1
				DllCall('ws2_32\WSAAddressToStringW', 'ptr', addr, 'uint', addrlen, 'ptr', 0, 'ptr', b := Buffer(s := 2048), 'uint*', &s), addr := StrGet(b)
			else addr := this.addr
			return ptr
		}

		/**
		 * Accept the connection of socket client.
		 * @param {typeof Socket.Client} clientType The class for socket instantiation.
		 * @returns {Socket.Client}
		 */
		AcceptAsClient(clientType := Socket.Client) {
			ptr := this._accept(&addr)
			sock := { base: clientType.Prototype, addr: addr, ptr: ptr }
			sock.UpdateMonitoring()
			return sock
		}
	}
}
