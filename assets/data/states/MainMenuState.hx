function update() {
    if (FlxG.keys.justPressed.TAB) {
        FlxG.switchState(new ModState("Modlauncher"));
     }
}
