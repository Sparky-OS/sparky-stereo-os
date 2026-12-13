var d = desktops()[0];
d.wallpaperPlugin = "org.sparky.stereoimage";
d.currentConfigGroup = ["Wallpaper", "org.sparky.stereoimage", "General"];
d.writeConfig("Image", "file:///usr/share/wallpapers/SparkyStereoOctavePeaks/");
d.reloadConfig();
d.addWidget("org.kde.plasma.analogclock", 135, 20, 230, 230);
d.addWidget("org.kde.plasma.calculator", 1690, 30, 216, 320);
print("ok " + d.widgets().length);
