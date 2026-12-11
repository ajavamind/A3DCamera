/**
 * Image Receiver app for 3D Photo Booth local area network
 * Copyright 2025-2026, Andy Modla All Rights Reserved
 */

/**
 * A Processing Java windows sketch for downloading stereoscopic images from a http server
 * It waits for a broadcast UDP message to make a request to download an image file.
 * The image file is converted to anaglyph for the main window display and
 * if a second display window exits to show it on that monitor as full SBS.
 */


import java.net.InterfaceAddress;
import java.net.NetworkInterface;
import java.net.SocketException;
import java.util.Enumeration;

import java.io.InputStream;
import java.io.FileOutputStream;
import java.net.URL;

import java.util.List;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;

import java.util.HashMap;
import java.io.File;
import java.io.BufferedReader;
import java.io.PrintWriter;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.IOException;

private static final boolean DEBUG = false;
private static String renderer = P2D;
public static final String BASE_FOLDER = "Pictures";
public static final String SAVE_FOLDER = "A3DCamera";

final PApplet projector = new ProjectorSketch();

String deviceName;
//private UdpRemoteControl udpRemoteControl;
String hostIp;
int port = 8000;
String version = "1.0";
volatile public String path;
// Review Global variables
ArrayList<String> sbsImageFiles; // List of links to image files stored in folder /DCIM/A3DCamera
volatile int currentIndex = -1;  // current index into sbsImageFiles for review
File photoFolder;
boolean first = true;

int nMonitors = 2; // number of Monitors for display
volatile PImage photo;
volatile PImage interlacedImage;
volatile PImage anaImage;
volatile PImage leftImage;
volatile PImage rightImage;
PImage[] imagePair;

String testImage;
String testImage1 = "IMG_20260330_145622_2x1.jpg";
String testImage2 = "IMG_20261025_123140_2x1.jpg";
String testImage3 = "IMG_20261025_123140align2160_2x1.JPG";

volatile boolean ready = false;
volatile boolean show = false;
volatile boolean stereo = false;
volatile public boolean newPhoto = false;
volatile boolean statusDisplay = false;
volatile boolean debugLoadImage = true;//false;

private static final int NO_CONVERSION = 0;
private static final int COLUMN_INTERLACE = 1;
private static final int ROW_INTERLACE = 2;
private static final int ANAGLYPH = 3;
private static final int SBS = 4;
int conversion = NO_CONVERSION;

private static final String[] conversionName = {"NONE", "COLUMN", "ROW", "ANAGLYPH", "SBS"};
float xOffset;
int sOffset;
float ar;
float sar;

int ScreenWidth;
int ScreenHeight;
String message1="No Errors";
String message2="";

// The callback function must accept a File object as its parameter
void folderSelected(File selection) {
  if (selection == null) {
    println("Window was closed or the user hit cancel.");
    photoFolder = null;
  } else {
    // Successfully selected a directory
    photoFolder = selection;
    println("User selected folder path: " + selection.getAbsolutePath());
    loadImageFileList();
  }
}

void readFolder() {
  System.out.println("selectFolder()");

  //if (udpRemoteControl == null) {
  //  println("setup UDP receiver");
  //  udpRemoteControl = new UdpRemoteControl();
  //  hostIp = udpRemoteControl.getHostnameAddress();
  //  println("hostIp="+hostIp);

  //  udpRemoteControl.setUdpReceiver( hostIp);
  //  String broadcastIp = udpRemoteControl.getBroadcastAddress();
  //  println("Broadcast Ip="+broadcastIp);
  //}
}

void onDestroy() {
  System.out.println("onDestroy");
  //stop UDP receiver on destroy of activity
  //udpRemoteControl.destroy();
  //udpRemoteControl = null;
  imageDestroy();
}


// Processing ==============================================================
int lastKeyCode= -1;

void keyPressed() {
  lastKeyCode = keyCode;
  println("Keycode("+keyCode+")");
}

void mousePressed() {
  statusDisplay = !statusDisplay;
}

void setup() {
  fullScreen(renderer, 1);
  orientation(LANDSCAPE);
  conversion = ANAGLYPH;
  testImage = testImage2;
  background(0); // Black background
  frameRate(30);

  println("setup() ready="+ready);
  System.gc();
  if (path == null) {
    debugLoadImage = true;
    path = testImage;
    newPhoto = true;
  }
  if (nMonitors > 1) {
    runSketch(new String[] { "--display=2", "--present", "Projector" }, projector);
  }
}

void draw() {
  background(0);
  textSize(48);
  fill(255);

  if (first) {
    // Launch the folder selection window
    selectFolder("Select a SBS 3D Photo Folder to display:", "folderSelected");
    first = false;
  }

  // Process key commands
  if (lastKeyCode > 0) {
    background(0);
    if (lastKeyCode == 32) {  // space bar toggles debug image
      debugLoadImage = !debugLoadImage;
      if (debugLoadImage) {
        if (testImage == testImage2) {
          testImage = testImage3;
        } else {
          testImage = testImage2;
        }
        newPhoto = true;
      }
    } else if (lastKeyCode == LEFT) {  //
      if (sbsImageFiles.size() > 0) {
        if (currentIndex == 0) {
          currentIndex = sbsImageFiles.size()-1;
        } else {
          currentIndex--;
        }
        newPhoto = true;
      }
    } else if (lastKeyCode == RIGHT) {  //
      if (sbsImageFiles.size() > 0) {
        if (currentIndex >= sbsImageFiles.size()-1) {
          currentIndex = 0;
        } else {
          currentIndex++;
        }
        newPhoto = true;
      }
    } else if (lastKeyCode == UP ) {  //
      conversion++;
      if (conversion >= conversionName.length) {
        conversion = NO_CONVERSION;
      }
      newPhoto = true;
    } else if (lastKeyCode == DOWN) {  //
      conversion--;
      if (conversion < 0) {
        conversion = SBS;
      }
      newPhoto = true;
      //} else if (lastKeyCode == KeyEvent.KEYCODE_VOLUME_UP) {  // volume up
      //  conversion++;
      //  if (conversion >= conversionName.length) {
      //    conversion = NO_CONVERSION;
      //  }
      //  newPhoto = true;
      //} else if (lastKeyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
      //  conversion--;
      //  if (conversion < 0) {
      //    conversion = SBS;
      //  }
      //  newPhoto = true;
    } else if (lastKeyCode >= '0' && lastKeyCode < ('0' + conversionName.length)) {
      int kc = lastKeyCode - '0';
      conversion = (kc >= 0 && kc < conversionName.length) ? kc: 0;
      newPhoto = true;
    } else if (lastKeyCode == 10) {
      statusDisplay = !statusDisplay;
    }
    lastKeyCode = -1; // clear keyCode

    displayStatus();
  }

  //String temp = udpRemoteControl.getUrlSource();
  String temp = "";
  if (currentIndex >= 0) temp = sbsImageFiles.get(currentIndex);

  if (!temp.equals("") && newPhoto) {
    path = temp;
    println("getUrlSource = "+path);
    debugLoadImage = false;
  }

  if (path != null && path.length() > 0 && newPhoto) {
    imageDestroy(); // force recycle when newPhoto is loaded
    System.gc();
    try {
      System.out.println("loadImage("+path+")");
      if (!debugLoadImage) {
        //if (LETV) {
        //  photo = loadImageScaling(path);
        //} else {
        photo = loadImage(path); //requestImage(path);
        //}
      } else {
        photo = loadImage(testImage);
      }
      if (photo != null && photo.width>0 && photo.height>0) {
        System.out.println("Valid image path="+ path + " photo w="+photo.width + " h="+photo.height);
        // save in list
      } else {
        message1 = "loadImage path="+path + " photo null or not read";
      }
      if (path.contains("_2x1.")) {  // check if stereo suffix present
        stereo = true;
      } else {
        stereo = false;
      }
      ready = true;
      newPhoto = false;
    }
    catch (Exception ex) {
      System.out.println(ex.getClass().getSimpleName());
      //ready = false;
      System.out.println("error loadImage "+path);
      fill(255);
      message1 = "loadImage exception "+ ex.getClass().getSimpleName();
      message2 = "path="+path;
      newPhoto = false;
    }
  }
  if (ready && photo !=null && photo.width >0 && photo.height>0) {
    if (stereo) {
      // Convert image format for stereo display

      recycle(leftImage);
      recycle(rightImage);

      imagePair = splitImageLR(photo);
      leftImage = imagePair[0];
      rightImage = imagePair[1];
      imagePair[0] = null;
      imagePair[1] = null;

      // check for conversion types
      switch(conversion) {
        //case COLUMN_INTERLACE:
        //case ROW_INTERLACE:
        //  //interlacedImage = interlaced3D(conversion, leftImage, rightImage, width, height);
        //  sOffset = (width - interlacedImage.width)/2;
        //  sar = (float)interlacedImage.width / (float)interlacedImage.height;
        //  break;
      case ANAGLYPH:
        anaImage = colorAnaglyph3D(leftImage, rightImage, 0, 0);
        break;
      case SBS:
        // assumes photo is split only
        break;
      default:
        break;
      }
    }
    ready = false;
    show = true;
    newPhoto = false;
    println("photo processed conversion="+conversionName[conversion] + " stereo="+stereo);
  }
  if (show ) {
    //background(0);

    //if ((conversion == COLUMN_INTERLACE) && stereo) {
    //  if (interlacedImage.width < interlacedImage.height)
    //    image(interlacedImage, sOffset, 0);
    //  else
    //    image(interlacedImage, sOffset, 0);
    //} else if (conversion == ROW_INTERLACE && stereo) {
    //  if (interlacedImage.width < interlacedImage.height)
    //    image(interlacedImage, sOffset, 0);
    //  else
    //    image(interlacedImage, sOffset, 0);
    //} else
    if (conversion == ANAGLYPH && stereo) {
      if (anaImage != null) {
        ar = (float)anaImage.width / (float)anaImage.height;
        xOffset = ((float)width - ((float)height*ar))/2.0;
        image(anaImage, xOffset, 0, (float)height*ar, height);
      }
    } else if (conversion == SBS) {
      xOffset = 0; //(width- photo.width)/2;
      ar = (float)photo.width / (float)photo.height;
      // assume SBS
      float h = ((float)width)/ar;
      image(photo, 0, ((float)height-h)/2, width, h);
    } else { // no conversion
      xOffset = 0; //(width- photo.width)/2;
      ar = (float)photo.width / (float)photo.height;
      image(photo, xOffset, 0, (float)height*ar, height);
    }
    if (statusDisplay) {
      displayStatus();
    }
  }
}


/**
 * Load image file list from folder storage
 *
 * @return true if images loaded, false if failed to load any image
 */
public boolean loadImageFileList() {
  sbsImageFiles = new ArrayList<String>();

  // Get the external storage directory
  //File externalStorage = Environment.getExternalStorageDirectory();
  // File saveFolder = new File(BASE_FOLDER + File.separator + SAVE_FOLDER);
  //File saveFolder = new File(BASE_FOLDER);
  File saveFolder = photoFolder;
  if (DEBUG) println("saveFolder=" + saveFolder.getAbsolutePath());
  if (!saveFolder.exists() || !saveFolder.isDirectory()) {
    if (DEBUG) PApplet.println("Folder not found: " + saveFolder.getAbsolutePath());
    return false;
  }

  // Get all JPG/JPEG files
  File[] files = saveFolder.listFiles();
  if (files != null) {
    for (File file : files) {
      if (file.isFile()) {
        String name = file.getName().toLowerCase();
        if (DEBUG) println("sbs file name: " + name);
        String fullPath = file.getAbsolutePath();
        if (DEBUG) println("sbs file path: " + fullPath);
        if (fullPath.toLowerCase().endsWith(".jpg") || fullPath.toLowerCase().endsWith(".jpeg")) {
          String nameWithoutExt = fullPath.substring(0, fullPath.lastIndexOf('.'));
          if (DEBUG) println("nameWithoutExt: " + nameWithoutExt);
          if (nameWithoutExt.toLowerCase().endsWith("_2x1")) {
            boolean sbsFilesAdded = sbsImageFiles.add(fullPath);
            if (sbsFilesAdded) println("sbs file added: " + fullPath);
          }
        }
      }
    }
  }

  // Sort list in ascending order
  Collections.sort(sbsImageFiles);

  currentIndex = sbsImageFiles.size() - 1;
  if (DEBUG) PApplet.println("Found " + sbsImageFiles.size());
  if (currentIndex < 0) {
    return false;
  }
  if (DEBUG) println("Last: " + sbsImageFiles.get(currentIndex));

  return true;
}

void recycle(PImage leftImage, PImage rightImage) {
  recycle(leftImage);
  recycle(rightImage);
}

void recycle(PImage img) {
  if (img == null) return;
}

void imageDestroy() {
  recycle(photo);
  recycle(interlacedImage);
  recycle(anaImage);
  recycle(leftImage);
  recycle(rightImage);
}

void displayStatus() {
  int margin = 50;
  displayStatus(margin);
  if (stereo && conversion == SBS) {
    margin = width/2+50;
  }
}

void displayStatus(int margin) {
  int voffset = 2*height/10;
  int inc = 50;

  fill(0x80404040);
  text(message1, margin, voffset);
  voffset += inc;
  text(message2, margin, voffset);
  voffset += inc;
  voffset += inc;
  text("Photo Receiver version "+ version + " ", margin, voffset );
  voffset += inc;
  text("Listening On "+hostIp+":"+ port, margin, voffset);
  voffset += inc;
  text("stereo="+stereo+ " conversion="+conversionName[conversion], margin, voffset );
  voffset += inc;
  text("screen width="+width +" height="+height, margin, voffset);
  voffset += inc;
  text("testImage="+debugLoadImage, margin, voffset);
  voffset += inc;
  text(path, margin, voffset);
  voffset += inc;
}

// scanImage to make it known to Android file system and apps like Gallery, etc.
// Not needed when using Downloader service.
void scanImage(String absolutePath) {
  // Trigger media scanner to make image visible in gallery
  //MediaScannerConnection.scanFile(getContext(), new String[]{absolutePath},
  //  new String[]{"image/jpg"}, null);
  System.out.println( "MediaScannerConnection.scanFile Image saved: " + absolutePath);
}

//-------------------------------------------------------------------------------------

// 2nd Monitor
class ProjectorSketch extends PApplet {
  // monitor display resolution
  int displayWidth = 3840; // overrides main sketch display size
  int displayHeight = 2160;

  void settings() {
    println("2nd Monitor size displayWidth="+ displayWidth + " displayHeight="+displayHeight);
    size(displayWidth, displayHeight, renderer); // 2nd display size
  }

  void setup() {
    smooth(4);
  }

  // draw current stereo SBS photo from the main sketch
  void draw() {
    background(0);
    xOffset = 0;
    if (photo != null && photo.width>0) {
      ar = (float)photo.width / (float)photo.height;
      // assumes SBS
      float h = ((float)displayWidth)/ar;
      image(photo, 0, ((float)displayHeight-h)/2, displayWidth, h);
    }
  }
}
