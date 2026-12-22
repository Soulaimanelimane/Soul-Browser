CC = clang
CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter
FRAMEWORKS = -framework Cocoa -framework WebKit -framework QuartzCore
SRCS = main.m AppDelegate.m TabInfo.m Theme.m SBTabCell.m SBURLField.m SBDownloadManager.m SBPrivacyManager.m SBAIAssistant.m SBLocalization.m
TARGET = SoulBrowser

all: $(TARGET)

$(TARGET): $(SRCS)
	$(CC) $(CFLAGS) $(FRAMEWORKS) $(SRCS) -o $(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all clean
