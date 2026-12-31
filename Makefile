CXX = xcrun -sdk iphoneos clang++
CXXFLAGS = -arch arm64e -std=c++17 -fPIC -O2 -fobjc-arc -IProject/ImGui -IProject/ImGui/backends
FILES = $(wildcard Project/Main/*.mm) Project/ImGui/imgui.cpp Project/ImGui/imgui_draw.cpp Project/ImGui/imgui_tables.cpp Project/ImGui/imgui_widgets.cpp Project/ImGui/backends/imgui_impl_metal.mm
all: iCodeX.dylib
Project/ImGui/imgui.cpp:
	curl -L -o imgui.zip https://github.com/ocornut/imgui/archive/refs/tags/v1.91.5.zip
	unzip -o imgui.zip
	rm -rf Project/ImGui && mkdir -p Project && mv imgui-1.91.5 Project/ImGui
iCodeX.dylib: $(wildcard Project/Main/*.mm) Project/ImGui/imgui.cpp
	$(CXX) $(CXXFLAGS) -dynamiclib -framework UIKit -framework Foundation -framework CoreGraphics -framework Metal -framework MetalKit -framework QuartzCore -o $@ $(FILES)