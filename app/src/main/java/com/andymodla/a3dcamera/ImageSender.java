package com.andymodla.a3dcamera;

import android.content.Context;
import android.graphics.Bitmap;
import android.net.nsd.NsdManager;
import android.net.nsd.NsdServiceInfo;
import android.util.Log;

import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;

public class ImageSender {
    private static final String TAG = "A3DCamera";

    //private NsdManager nsdManager;
    //private NsdManager.DiscoveryListener discoveryListener;
    private String targetImageUrl;
    private OkHttpClient httpClient = new OkHttpClient();
    private Parameters parameters;
    private Context context;
    private UdpRemoteControl udpRemoteControl;

    // constructor
    public ImageSender(Context context, Parameters parameters, UdpRemoteControl udpRemoteControl) {
        //nsdManager = (NsdManager) context.getSystemService(Context.NSD_SERVICE);
        this.parameters = parameters;
        this.context = context;
        this.udpRemoteControl = udpRemoteControl;
    }

    public void sendImageUrl(String ip, int port, String imageUrl) {
        if (imageUrl == null || imageUrl.isEmpty()) {
            Log.d(TAG, "sendImageUrl null or empty imageUrl");
            return;
        }
        this.targetImageUrl = imageUrl;
        try {
            int uc = parameters.getUdpControl();
            if (((uc & Parameters.UDP_CONTROL_TRANSMIT)) == Parameters.UDP_CONTROL_TRANSMIT) {
                sendUrlBroadcast(targetImageUrl);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        //initializeDiscoveryListener();
        //nsdManager.discoverServices("_img-receiver._tcp", NsdManager.PROTOCOL_DNS_SD, discoveryListener);
    }

//    private void initializeDiscoveryListener() {
//        discoveryListener = new NsdManager.DiscoveryListener() {
//            @Override
//            public void onServiceFound(NsdServiceInfo serviceInfo) {
//                // Found a service! Now resolve it to get the IP.
//                nsdManager.resolveService(serviceInfo, new NsdManager.ResolveListener() {
//                    @Override
//                    public void onServiceResolved(NsdServiceInfo resolvedService) {
//                        //String ip = resolvedService.getHost().getHostAddress();
//                        //int port = resolvedService.getPort();
//                        String ip = "10.0.0.50";   // 3D tablet
//                        int port = 9000;
//                        sendUrlToReceiver(ip, port, targetImageUrl);
//                    }
//
//                    @Override
//                    public void onResolveFailed(NsdServiceInfo serviceInfo, int errorCode) {}
//                });
//            }
//
//            @Override public void onDiscoveryStarted(String regType) {}
//            @Override public void onServiceLost(NsdServiceInfo serviceInfo) {}
//            @Override public void onDiscoveryStopped(String serviceType) {}
//            @Override public void onStartDiscoveryFailed(String serviceType, int errorCode) { nsdManager.stopServiceDiscovery(this); }
//            @Override public void onStopDiscoveryFailed(String serviceType, int errorCode) { nsdManager.stopServiceDiscovery(this); }
//        };
//    }

    private void sendUrlToReceiver(String ip, int port, String urlToSend) {
        if (ip == null || ip.isEmpty() || port <= 0 || urlToSend == null || urlToSend.isEmpty())
            return;
        // Construct the URL for our HTTPD server
        String fullUrl = "http://" + ip + ":" + port + "?imageUrl=" + urlToSend;
        // Creates a new client sharing the same connection pool but with custom timeouts
        Log.d(TAG, "sendUrlToReceiver: " + fullUrl);
        //OkHttpClient extendedClient = httpClient.newBuilder")
        OkHttpClient extendedClient = httpClient.newBuilder()
                .readTimeout(60, TimeUnit.SECONDS)
                .connectTimeout(60, TimeUnit.SECONDS)
                .build();

        new Thread(() -> {
            try {
                Request request = new Request.Builder().url(fullUrl).build();
                try (Response response = extendedClient.newCall(request).execute()) {
                    // Success! The receiver now has the intent to download.
                }
            } catch (Exception e) {
                Log.d(TAG, "Exception in sendUrlToReceiver: " + e.getMessage());
            } finally {

            }
        }).start();
    }

    private void sendUrlBroadcast(String urlToSend) {
        // Construct the URL for our UDP transmitter

        Log.d(TAG, "sendUrlBroadcast: " + urlToSend);
        new Thread(() -> {
            try {
                Thread.sleep(1000);
                udpRemoteControl.sendBroadcast(urlToSend);
            } catch (Exception e) {
                //e.printStackTrace();
                Log.d(TAG, "Exception in sendUrlToReceiver: " + e.getMessage());
            } finally {

            }
        }).start();
    }

    /**
     * Send image to local RFDetr client frontend to RFDetr AI model server
     * @param ip
     * @param port
     * @param bitmap
     */
    private void sendImageToDetector(String ip, int port, Bitmap bitmap) {
        // local RFdetr AI model at ip:port

        if (ip == null || ip.isEmpty() || port <= 0 || bitmap == null)
            return;

        // Construct the URL for our HTTPD server
        String fullUrl = "http://" + ip + ":" + port ;
        // Creates a new client sharing the same connection pool but with custom timeouts
        Log.d(TAG, "Image detector endpoint: " + fullUrl);
        //OkHttpClient extendedClient = httpClient.newBuilder")
        OkHttpClient extendedClient = httpClient.newBuilder()
                .readTimeout(60, TimeUnit.SECONDS)
                .connectTimeout(60, TimeUnit.SECONDS)
                .build();

        new Thread(() -> {
            try {
                Request request = new Request.Builder().url(fullUrl).build();
                try (Response response = extendedClient.newCall(request).execute()) {
                    // Success! The receiver now has the intent to download.
                }
            } catch (Exception e) {
                //e.printStackTrace();
                Log.d(TAG, "Exception in sendUrlToReceiver: " + e.getMessage());
            } finally {

            }
        }).start();
    }


}

