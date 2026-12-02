# JRT Sales sample database

`jrt_sales_demo.sqlite` is a restore-ready Motor Parts POS database with 30 motorcycle-parts products and 30 sample transactions dated across the past 30 days. Money is stored in centavos, matching the app.

## Restore in the app

1. Back up your current shop data first. Restoring replaces the local products, sales, users, and settings.
2. Copy `jrt_sales_demo.sqlite` to the phone.
3. In the app, open **Settings → Backup and restore → Restore from file** and select the `.sqlite` file. Confirm using the PIN for the admin account currently on the phone.
4. After restore, sign in as **Admin** with PIN **1234** and choose a new PIN when prompted. A recovery code setup follows.

The included **Sample Cashier** account uses PIN **2468**.

`jrt_sales_demo.sql` is a complete SQL dump for manual SQLite use. The app's **Restore from file** accepts the `.sqlite` backup, not the raw `.sql` text file.
