import funkin.backend.assets.ModsFolder;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.text.FlxText.FlxTextAlign;
import flixel.addons.display.FlxBackdrop;
import funkin.backend.paths.Paths;
import flixel.system.FlxSound;
import flixel.util.FlxTimer;
import sys.FileSystem;
import sys.io.File;
import haxe.Json;
import openfl.display.BitmapData;
import openfl.media.Sound;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.graphics.frames.FlxAtlasFrames;

var mods:Array<String>;
var selection:Int = 0;
var menuMusic:FlxSound;

var bgImage:FlxSprite;
var grid:FlxBackdrop;
var middleBar:FlxSprite;
var modBgOverlay:FlxSprite;
var modBgAnim:FlxSprite;
var instructionsText:FlxText;
var modNameText:FlxText;
var modIcon:FlxSprite;
var modBgShadow:FlxSprite;

var acceptingInput:Bool = true;
var introDelay:Float = 0.3;
var hasIcon:Bool = true;

function create() {
    mods = ModsFolder.getModsList();
    mods.push(null);

    bgmain = new FlxSprite(0, 0);
    bgmain.makeGraphic(FlxG.width, FlxG.height + 100, FlxColor.WHITE);
    add(bgmain);

    bgImage = new FlxSprite(0, 0).loadGraphic(Paths.image("bg"));
    bgImage.setGraphicSize(FlxG.width, FlxG.height + 100);
    bgImage.updateHitbox();
    bgImage.alpha = 0.4;
    add(bgImage);

    grid = new FlxBackdrop(Paths.image("grid"));
    grid.velocity.set(-30, -30);
    grid.alpha = 0.1;
    add(grid);

    middleBar = new FlxSprite(-150, FlxG.height / 5 - 25);
    middleBar.makeGraphic(FlxG.width + 1000, 450, FlxColor.WHITE);
    add(middleBar);

    modBgShadow = new FlxSprite().makeGraphic(1, 1, FlxColor.GRAY);
    modBgShadow.alpha = 0.1;
    add(modBgShadow);

    modBgOverlay = new FlxSprite(middleBar.x, middleBar.y);
    add(modBgOverlay);

    modBgAnim = new FlxSprite();
    modBgAnim.visible = false;
    add(modBgAnim);

    modIcon = new FlxSprite();
    modIcon.screenCenter();
    add(modIcon);

    instructionsText = new FlxText(0, middleBar.y - 50, FlxG.width,
        "LEFT / RIGHT to navigation  |  ENTER to select  |  ~ for mod info  |  ESC to exit");
    instructionsText.setFormat(null, 18, FlxColor.BLACK, FlxTextAlign.CENTER);
    add(instructionsText);

    modNameText = new FlxText(0, FlxG.height * 0.85, FlxG.width, "");
    modNameText.setFormat(null, 24, FlxColor.BLACK, FlxTextAlign.CENTER);
    add(modNameText);

    FlxG.sound.playMusic(Paths.music("mlmusic"), 0.7, true);
    menuMusic = FlxG.sound.music;

    updateSelection();
}

function update(elapsed:Float) {
    if (!acceptingInput) return;

    if (FlxG.keys.justPressed.ESCAPE || controls.BACK) {
        FlxG.sound.music.stop();
        FlxG.switchState(new MainMenuState());
        return;
    }

    if (controls.RIGHT_P || FlxG.keys.justPressed.RIGHT)
        changeSelectionAnimated(1);

    if (controls.LEFT_P || FlxG.keys.justPressed.LEFT)
        changeSelectionAnimated(-1);

    if (controls.ACCEPT || FlxG.keys.justPressed.ENTER) {
        acceptingInput = false;
        playEnterSound(mods[selection]);
        playSelectAnimation(mods[selection]);
    }
}

function changeSelectionAnimated(change:Int) {
    acceptingInput = false;

    var oldIconX = modIcon.x;
    var oldIconY = modIcon.y;
    var oldOverlayX = modBgOverlay.x;
    var oldOverlayY = modBgOverlay.y;

    selection += change;
    if (selection < 0) selection = mods.length - 1;
    if (selection >= mods.length) selection = 0;

    FlxG.sound.play(Paths.sound("switch"));

    var direction = change > 0 ? -1 : 1;
    var moveDistance = FlxG.width * 0.5;

    updateSelection();

    modIcon.x = oldIconX - direction * moveDistance;
    modIcon.y = oldIconY;
    modBgOverlay.x = oldOverlayX - direction * moveDistance;
    modBgOverlay.y = oldOverlayY;

    FlxTween.tween(modIcon, { x: oldIconX }, 0.25, { ease: FlxEase.quadOut });
    FlxTween.tween(modBgOverlay, { x: oldOverlayX }, 0.25, {
        ease: FlxEase.quadOut,
        onComplete: function() acceptingInput = true
    });
}

function updateSelection() {
    modNameText.text = mods[selection] != null ? mods[selection] : "Disable Mods";
    loadModIcon(mods[selection]);
    loadModBg(mods[selection]);
}

function loadModIcon(modName:String) {
    var sizeX = 200;
    var sizeY = 200;
    introDelay = 0.3;
    hasIcon = true;

    var isMain = false;
    var isNoIcon = false;

    if (modName != null) {
        var infoPath = 'mods/$modName/meta/info.json';
        if (FileSystem.exists(infoPath)) {
            var data = Json.parse(File.getContent(infoPath));
            if (data.iconSize != null) {
                sizeX = data.iconSize.x;
                sizeY = data.iconSize.y;
            }
            if (data.introDelay != null)
                introDelay = data.introDelay;
        }
    }

    if (modName == null) {
        modIcon.loadGraphic(Paths.image("main"));
        isMain = true;
    } else {
        var loaded = false;
        for (p in ['mods/$modName/meta/icon.png', 'mods/$modName/icon.png']) {
            if (FileSystem.exists(p)) {
                modIcon.loadGraphic(BitmapData.fromFile(p));
                loaded = true;
                break;
            }
        }
        if (!loaded) {
            modIcon.loadGraphic(Paths.image("no-icon"));
            hasIcon = false;
            isNoIcon = true;
        }
    }

    modIcon.setGraphicSize(sizeX, sizeY);
    modIcon.updateHitbox();
    modIcon.screenCenter(); 

    if (isMain || isNoIcon) {
        modIcon.offset.set(0, 0);
        modIcon.offset.set(320, 350);
    }

}

function loadModBg(modName:String) {
    modBgOverlay.visible = true;
    modBgShadow.visible = true;

    if (modName == null) {
        modBgOverlay.loadGraphic(Paths.image("main-bg"));
    } else if (!hasIcon) {
        modBgOverlay.loadGraphic(Paths.image("no-bg"));
    } else {
        var loaded = false;
        for (p in ['mods/$modName/meta/bg.png', 'mods/$modName/bg.png']) {
            if (FileSystem.exists(p)) {
                modBgOverlay.loadGraphic(BitmapData.fromFile(p));
                loaded = true;
                break;
            }
        }
        if (!loaded) {
            modBgOverlay.visible = false;
            modBgShadow.visible = false;
            return;
        }
    }

    modBgOverlay.setGraphicSize(FlxG.width + 500, 450);
    modBgOverlay.updateHitbox();
    modBgOverlay.x = middleBar.x;
    modBgOverlay.y = middleBar.y;

    modBgShadow.setGraphicSize(modBgOverlay.width + 30, modBgOverlay.height + 40);
    modBgShadow.updateHitbox();
    modBgShadow.x = middleBar.x - 15;
    modBgShadow.y = middleBar.y - 20;
}

function playSelectAnimation(modName:String) {
    FlxG.sound.music.stop();
    bgmain.alpha = 0;

    FlxTween.cancelTweensOf(modIcon.scale);
    modIcon.scale.set(0.2, 0.2);
    FlxTween.tween(modIcon.scale, { x: 0.3, y: 0.3 }, introDelay, { ease: FlxEase.quadOut });

    modBgAnim.visible = true;
    modBgAnim.alpha = 1;

    var atlasLoaded = false;

    if (modName != null) {
        var base = 'mods/$modName/meta/bg-anim';
        if (FileSystem.exists(base + '.png') && FileSystem.exists(base + '.xml')) {
            modBgAnim.frames = FlxAtlasFrames.fromSparrow(BitmapData.fromFile(base + '.png'), File.getContent(base + '.xml'));
            atlasLoaded = true;
        }
    }

    if (!atlasLoaded) {
        var fallback = modName == null ? "main-bg-anim" : "no-bg-anim";
        if (Assets.exists(Paths.image(fallback)))
            modBgAnim.loadGraphic(Paths.image(fallback), true, 0, 0);
        else
            modBgAnim.visible = false;
    }

    modBgAnim.setGraphicSize(modBgOverlay.width, modBgOverlay.height);
    modBgAnim.updateHitbox();
    modBgAnim.x = modBgOverlay.x;
    modBgAnim.y = modBgOverlay.y;

    if (modBgAnim.frames != null && modBgAnim.animation != null) {
        modBgAnim.animation.add("play", [for (i in 0...modBgAnim.frames.numFrames) i], 24, false);
        modBgAnim.animation.play("play", true);
    }



    var fadeTime = introDelay * 0.5;
    FlxTween.tween(bgImage, { alpha: 0 }, fadeTime);
    FlxTween.tween(grid, { alpha: 0 }, fadeTime);
    FlxTween.tween(middleBar, { alpha: 0 }, fadeTime);
    FlxTween.tween(modBgAnim, { alpha: 0 }, fadeTime);
    FlxTween.tween(modBgShadow, { alpha: 0 }, fadeTime);
    FlxTween.tween(instructionsText, { alpha: 0 }, fadeTime);
    FlxTween.tween(modNameText, { alpha: 0 }, fadeTime);

    new FlxTimer().start(introDelay, function(_) {
        ModsFolder.switchMod(modName);
    });
}

function playEnterSound(modName:String) {
    if (modName == null) return;
    var path = 'mods/$modName/meta/mlselected.ogg';
    if (FileSystem.exists(path))
        FlxG.sound.play(Sound.fromFile(path));
}
