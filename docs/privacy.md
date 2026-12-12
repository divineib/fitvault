# privacy and security

fitvault keeps everything on your phone and locks it behind a pin or face id.

<p align="center">
  <img src="screenshots/81-lock-screen.png" width="300" alt="lock screen" />
  <img src="screenshots/79-security.png" width="300" alt="security checks" />
</p>

## how your data is kept

- everything is saved in one database file, encrypted with sqlcipher using a random 256-bit key.
- the key lives in the iphone keychain. it stays on this device and can only be read while the phone is unlocked.
- the database file is left out of icloud and computer backups.
- there are no accounts and no servers. the only thing that leaves the phone is the words you type into food search.

## the lock

- the first time you open the app, you make a pin of 4 to 6 digits. it's only stored as a salted hash (pbkdf2-sha256, 600,000 rounds), never as the pin itself.
- you can turn on face id in **settings**. the pin always works too.
- after 5 wrong pins, the app makes you wait 30 seconds.
- the app locks itself after 2 minutes in the background. **lock now** in settings locks it right away.
- in the app switcher, a cover hides your data, even over the share sheet.

## the security screen

open **settings**, then **security**, to see live checks: the file is encrypted, it can't be opened without the key, the key is in the keychain and stays on this device, and the pin is a salted hash.
