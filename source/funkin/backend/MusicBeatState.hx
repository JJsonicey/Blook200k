package funkin.backend;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.math.FlxMath;

import funkin.backend.scripting.DummyScript;
import funkin.backend.scripting.Script;
import funkin.backend.scripting.ScriptPack;
import funkin.backend.scripting.events.*;

import funkin.backend.system.Conductor;
import funkin.backend.system.Controls;
import funkin.backend.system.GraphicCacheSprite;
import funkin.backend.system.framerate.Framerate;
import funkin.backend.system.interfaces.IBeatReceiver;
import funkin.backend.system.interfaces.IBeatCancellableReceiver;

import funkin.options.PlayerSettings;

/**
 * Base class for all states.
 */
class MusicBeatState extends FlxState implements IBeatCancellableReceiver
{
	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	public var graphicCache:GraphicCacheSprite = new GraphicCacheSprite();
	public var cancelConductorUpdate:Bool = false;

	// ========================
	// CONDUCTOR GETTERS
	// ========================
	public var curStep(get, never):Int;
	public var curBeat(get, never):Int;
	public var curMeasure(get, never):Int;
	public var curStepFloat(get, never):Float;
	public var curBeatFloat(get, never):Float;
	public var curMeasureFloat(get, never):Float;
	public var songPos(get, never):Float;

	inline function get_curStep() return Conductor.curStep;
	inline function get_curBeat() return Conductor.curBeat;
	inline function get_curMeasure() return Conductor.curMeasure;
	inline function get_curStepFloat() return Conductor.curStepFloat;
	inline function get_curBeatFloat() return Conductor.curBeatFloat;
	inline function get_curMeasureFloat() return Conductor.curMeasureFloat;
	inline function get_songPos() return Conductor.songPosition;

	// ========================
	// CONTROLS
	// ========================
	public var controls(get, never):Controls;
	public var controlsP1(get, never):Controls;
	public var controlsP2(get, never):Controls;

	inline function get_controls() return PlayerSettings.solo.controls;
	inline function get_controlsP1() return PlayerSettings.player1.controls;
	inline function get_controlsP2() return PlayerSettings.player2.controls;

	// ========================
	// SCRIPTING
	// ========================
	public var stateScripts:ScriptPack;
	public var scriptsAllowed:Bool = true;

	public static var lastScriptName:String = null;
	public static var lastStateName:String = null;

	public var scriptName:String = null;

	public static var skipTransOut:Bool = false;
	public static var skipTransIn:Bool = false;

	public static var ALLOW_DEV_RELOAD:Bool = true;

	public function new(scriptsAllowed:Bool = true, ?scriptName:String)
	{
		super();
		this.scriptsAllowed = #if SOFTCODED_STATES scriptsAllowed #else false #end;

		if (lastStateName != (lastStateName = Type.getClassName(Type.getClass(this))))
			lastScriptName = null;

		this.scriptName = scriptName != null ? scriptName : lastScriptName;
		lastScriptName = this.scriptName;
	}

	function loadScript()
	{
		var className = Type.getClassName(Type.getClass(this));
		if (stateScripts == null)
			(stateScripts = new ScriptPack(className)).setParent(this);

		if (scriptsAllowed && stateScripts.scripts.length == 0)
		{
			var sName = scriptName != null
				? scriptName
				: className.substr(className.lastIndexOf(".") + 1);

			for (mod in funkin.backend.assets.ModsFolder.getLoadedMods())
			{
				var path = Paths.script('data/states/${sName}/LIB_$mod');
				var script = Script.create(path);
				if (script is DummyScript) continue;

				script.remappedNames.set(script.fileName, '$mod:${script.fileName}');
				stateScripts.add(script);
				script.load();
			}
		}
	}

	override function create()
	{
		loadScript();
		Framerate.offset.y = 0;
		super.create();
		call("create");
	}

	public override function createPost()
	{
		super.createPost();
		persistentUpdate = true;
		call("postCreate");
	}

	// ========================
	// ✅ FIXED UPDATE
	// ========================
	override function update(elapsed:Float)
	{
		// script hook
		call("update", [elapsed]);

		// TAB → Modlauncher (safe reflection; won't break builds without it)
		if (FlxG.keys.justPressed.TAB)
		{
			if (tryOpenModLauncher())
				return;
		}

		super.update(elapsed);
	}

	// ========================
	// MODLAUNCHER (reflection)
	// ========================
	private function tryOpenModLauncher():Bool
	{
		var candidates:Array<String> = [
			"Modlauncher",
			"ModLauncher",
			"funkin.menus.Modlauncher",
			"funkin.menus.ModLauncher",
			"funkin.menus.ModlauncherState",
			"funkin.menus.ModLauncherState",
			"funkin.backend.ModlauncherState",
			"funkin.backend.ModLauncherState"
		];

		for (c in candidates)
		{
			var cls = Type.resolveClass(c);
			if (cls != null)
			{
				var inst:Dynamic = Type.createInstance(cls, []);
				if (inst != null)
				{
					FlxG.switchState(cast inst);
					return true;
				}
			}
		}
		return false;
	}

	// ========================
	// BEAT EVENTS
	// ========================
	public function stepHit(curStep:Int):Void
	{
		for (e in members)
			if (e is IBeatReceiver)
				cast(e, IBeatReceiver).stepHit(curStep);

		call("stepHit", [curStep]);
	}

	public function beatHit(curBeat:Int):Void
	{
		for (e in members)
			if (e is IBeatReceiver)
				cast(e, IBeatReceiver).beatHit(curBeat);

		call("beatHit", [curBeat]);
	}

	public function measureHit(curMeasure:Int):Void
	{
		for (e in members)
			if (e is IBeatReceiver)
				cast(e, IBeatReceiver).measureHit(curMeasure);

		call("measureHit", [curMeasure]);
	}

	// ========================
	// UTIL
	// ========================
	public function lerp(v1:Float, v2:Float, ratio:Float, fpsSensitive:Bool = false)
	{
		return fpsSensitive
			? FlxMath.lerp(v1, v2, ratio)
			: CoolUtil.fpsLerp(v1, v2, ratio);
	}

	public function call(name:String, ?args:Array<Dynamic>, ?defaultVal:Dynamic):Dynamic
	{
		if (stateScripts != null)
			return stateScripts.call(name, args);
		return defaultVal;
	}

	public function event<T:CancellableEvent>(name:String, event:T):T
	{
		if (stateScripts != null)
			stateScripts.call(name, [event]);
		return event;
	}

	override function destroy()
	{
		super.destroy();
		graphicCache.destroy();
		call("destroy");
		stateScripts = FlxDestroyUtil.destroy(stateScripts);
	}
}
