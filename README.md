# Google Maps Autocomplete Example App

A Flutter application that provides location search functionality using Google Maps Places API with autocomplete suggestions.

## Features

- Real-time location search with autocomplete
- Debounced API calls for optimal performance
- Clean, modern UI with overlay suggestions
- Error handling and loading states
- Reusable location search widget
- Session token management for cost optimization

## Prerequisites

- Flutter SDK (3.0 or higher)
- A Google Cloud Platform account
- Google Maps API key with Places API enabled

## Google Cloud Console Setup

### Step 1: Create a Google Cloud Project

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Click on the project dropdown at the top of the page
3. Click "New Project"
4. Enter a project name (e.g., "Flutter Maps Autocomplete")
5. Click "Create"

### Step 2: Enable the Places API

1. In the Google Cloud Console, navigate to "APIs & Services" > "Library"
2. Search for "Places API"
3. Click on "Places API (New)" or "Places API"
4. Click the "Enable" button

### Step 3: Create an API Key

1. Navigate to "APIs & Services" > "Credentials"
2. Click "Create Credentials" at the top
3. Select "API Key"
4. Your API key will be generated and displayed
5. **Important**: Click "Restrict Key" to secure it

### Step 4: Restrict Your API Key (Recommended)

1. Under "Application restrictions":
   - For development: Select "None" (but remember to restrict before production)
   - For production: Select appropriate restriction based on your deployment

2. Under "API restrictions":
   - Select "Restrict key"
   - Check "Places API"
   - Click "Save"


## How It Works

1. User types in the search field
2. Input is debounced (500ms delay) to reduce API calls
3. Google Places Autocomplete API is called with a session token
4. Suggestions appear in an overlay dropdown
5. User selects a location
6. Selection is confirmed with a snackbar message

Google Maps Platform pricing: https://developers.google.com/maps/billing-and-pricing/pricing


## Security Best Practices

1. **Never commit your API key** to version control
2. **Restrict your API key** in Google Cloud Console
3. **Use environment variables** for sensitive data
4. **Monitor API usage** in Google Cloud Console to prevent unexpected charges


## License

This project is open source and available under the MIT License.
