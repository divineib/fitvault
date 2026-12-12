# run on your iphone

put fitvault on your own iphone with a mac and a free apple id.

## what you need

- a mac with xcode 27 or later
- an iphone on ios 17 or later, and a cable
- an apple id (a free one works)

## steps

1. plug the iphone into the mac and open `fitvault.xcodeproj` in xcode.
2. click the **fitvault** target, open **Signing & Capabilities**, and pick your apple id as the team. if xcode says the bundle id is taken, change `com.divineib.fitvault` to something of your own, like `com.yourname.fitvault`.
3. on the iphone, turn on **Developer Mode** in **Settings**, then **Privacy & Security**. the phone restarts.
4. pick your iphone at the top of xcode and press run.
5. the first time, the iphone won't open the app until you trust it. go to **Settings**, then **General**, then **VPN & Device Management**, and trust your apple id.

## good to know

with a free apple id, the app stops opening after 7 days. plug the phone back in and press run again, and your logs are still there.
