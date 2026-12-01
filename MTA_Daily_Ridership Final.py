import pandas as pd

df = pd.read_csv("MTA_Daily_Ridership.csv")

print(df.head())

print(df.shape)

print(df.describe())

print(df.info())

df['Date'] = pd.to_datetime(df['Date'])

print(df.info())

print(df.duplicated().sum())   # عدد الصفوف المكررة

print(df['Date'].duplicated().sum())   # تواريخ مكررة (كل يوم المفروض يظهر مرة واحدة)

print(df.isnull().sum())  # التأكد من القيم الناقصة

df.rename(columns={
    'Date': 'Date',
    'Subways: Total Estimated Ridership': 'Subways_Ridership',
    'Subways: % of Comparable Pre-Pandemic Day': 'Subways_Pct',
    'Buses: Total Estimated Ridership': 'Buses_Ridership',
    'Buses: % of Comparable Pre-Pandemic Day': 'Buses_Pct',
    'LIRR: Total Estimated Ridership': 'LIRR_Ridership',
    'LIRR: % of Comparable Pre-Pandemic Day': 'LIRR_Pct',
    'Metro-North: Total Estimated Ridership': 'MetroNorth_Ridership',
    'Metro-North: % of Comparable Pre-Pandemic Day': 'MetroNorth_Pct',
    'Access-A-Ride: Total Scheduled Trips': 'AccessARide_Trips',
    'Access-A-Ride: % of Comparable Pre-Pandemic Day': 'AccessARide_Pct',
    'Bridges and Tunnels: Total Traffic': 'BridgesTunnels_Traffic',
    'Bridges and Tunnels: % of Comparable Pre-Pandemic Day': 'BridgesTunnels_Pct',
    'Staten Island Railway: Total Estimated Ridership': 'StatenIsland_Ridership',
    'Staten Island Railway: % of Comparable Pre-Pandemic Day': 'StatenIsland_Pct'
}, inplace=True)

ridership_cols = ['Subways_Ridership', 'Buses_Ridership', 'LIRR_Ridership',
                  'MetroNorth_Ridership', 'AccessARide_Trips',
                  'BridgesTunnels_Traffic', 'StatenIsland_Ridership']


print("عدد الصفوف فيها صفر في الركاب:", (df[ridership_cols] == 0).any(axis=1).sum())


zero_rows = df[(df[ridership_cols] == 0).any(axis=1)]
print(zero_rows[['Date'] + ridership_cols])

df['Day'] = df['Date'].dt.day
df['Month'] = df['Date'].dt.month
df['Year'] = df['Date'].dt.year

df['Month_Name'] = df['Date'].dt.month_name()
df['Day_Name'] = df['Date'].dt.day_name()

df['IsWeekend'] = df['Date'].dt.dayofweek >= 5

print(df[['Date', 'Day', 'Month', 'Year']].head())

df.to_csv('MTA_Cleaned.csv', index=False)