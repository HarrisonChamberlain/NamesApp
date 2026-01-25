# App Store Submission Checklist for Names App

## ✅ Pre-Submission Requirements

### 1. Apple Developer Account
- [ ] Enroll in Apple Developer Program ($99/year)
- [ ] Verify Team ID: `VP7L4X7TX5` is active
- [ ] Ensure account is in good standing

### 2. App Store Connect Setup
- [ ] Create new app record in App Store Connect
- [ ] Verify Bundle ID: `HarrisonPersonal.Names-App` (or update if needed)
- [ ] Set app name (must be unique, max 30 characters)
- [ ] Choose primary category (likely "Productivity" or "Utilities")
- [ ] Write app description (max 4000 characters)
- [ ] Write promotional text (optional, max 170 characters)
- [ ] Add keywords (max 100 characters, comma-separated)
- [ ] Set support URL (required)
- [ ] Set marketing URL (optional)
- [ ] Set privacy policy URL (REQUIRED - see below)

### 3. App Assets Required
- [ ] App Icon (1024x1024px PNG, no transparency, no rounded corners)
  - Location: `Assets.xcassets/AppIcon.appiconset/`
  - Must be square, no alpha channel
- [ ] Screenshots (required for all device sizes you support):
  - iPhone 6.7" (iPhone 14 Pro Max, 15 Pro Max): 1290 x 2796
  - iPhone 6.5" (iPhone 11 Pro Max, XS Max): 1242 x 2688
  - iPhone 5.5" (iPhone 8 Plus): 1242 x 2208
  - iPad Pro 12.9": 2048 x 2732
  - iPad Pro 11": 1668 x 2388
  - At least 3 screenshots per device size
- [ ] App Preview videos (optional but recommended)

### 4. Privacy Requirements
- [ ] **Privacy Policy URL** (MANDATORY)
  - Must be publicly accessible
  - Must explain what data you collect and how you use it
  - Should mention:
    - Camera usage (for OCR scanning)
    - Microphone usage (for voice capture)
    - OpenAI API integration (user-provided API keys)
    - Data storage (local on device)
- [ ] Complete App Privacy details in App Store Connect:
  - [ ] Camera usage
  - [ ] Microphone usage
  - [ ] Data collection practices
  - [ ] Third-party data sharing (OpenAI - user's own API key)

### 5. Code Configuration
- [ ] Verify Bundle Identifier: `HarrisonPersonal.Names-App`
- [ ] Set Marketing Version: `1.0` (or update)
- [ ] Set Build Number: `1` (increment for each submission)
- [ ] Verify permission descriptions are clear:
  - Camera: "We need access to your camera to scan name cards and extract contact information."
  - Microphone: "We need access to your microphone to record voice notes and add people to your list."
- [ ] Remove any debug/test code
- [ ] Ensure no hardcoded API keys or secrets
- [ ] Test app works without API key configured (graceful degradation)

### 6. Testing Checklist
- [ ] Test on physical iPhone device (camera/microphone don't work in simulator)
- [ ] Test OCR scanning functionality
- [ ] Test voice capture functionality
- [ ] Test with and without OpenAI API key configured
- [ ] Test all navigation flows
- [ ] Test data persistence (app restart)
- [ ] Test error handling
- [ ] No crashes during normal usage
- [ ] Test on multiple iOS versions (minimum deployment target)
- [ ] Consider TestFlight beta testing first

### 7. App Store Review Guidelines Compliance
- [ ] App is fully functional
- [ ] No placeholder content
- [ ] All features work as described
- [ ] Clear user interface
- [ ] Proper error messages
- [ ] No misleading information
- [ ] Follows Human Interface Guidelines
- [ ] Respects user privacy
- [ ] No prohibited content

### 8. Build and Archive
- [ ] Select "Any iOS Device" or "Generic iOS Device" in Xcode
- [ ] Product → Archive
- [ ] Verify archive was created successfully
- [ ] Review archive details (version, build number, bundle ID)

### 9. Upload to App Store Connect
- [ ] Distribute App → App Store Connect
- [ ] Upload build (can take 30 minutes to several hours)
- [ ] Wait for processing email from Apple
- [ ] Verify build appears in App Store Connect

### 10. Submit for Review
- [ ] Complete all required App Store Connect information
- [ ] Answer export compliance questions
- [ ] Set pricing and availability
- [ ] Add review notes (optional but helpful):
  - Explain app functionality
  - Provide test account if needed
  - Note any special requirements
- [ ] Submit for review

## 📋 Important Notes

### Privacy Policy
You MUST have a privacy policy URL. It should cover:
- What data the app collects (camera images, microphone audio)
- How data is used (OCR processing, voice transcription)
- Where data is stored (locally on device)
- Third-party services (OpenAI API - user's own key)
- User rights and data deletion

You can host this on:
- Your own website
- GitHub Pages (free)
- Privacy policy generators (many free options)

### API Key Handling
Your current implementation is good - users provide their own OpenAI API key. This avoids App Store issues with:
- API key exposure
- Terms of service violations
- Cost concerns

Make sure your app:
- Works gracefully without an API key
- Clearly explains why the API key is needed
- Provides instructions on how to get one

### Common Rejection Reasons to Avoid
1. **Missing Privacy Policy URL** - Will be rejected immediately
2. **Incomplete App Information** - Missing screenshots, description, etc.
3. **Crashes or Bugs** - App must be stable
4. **Misleading Functionality** - App must do what it says
5. **Placeholder Content** - All content must be real
6. **Insufficient Permissions Explanation** - Your descriptions look good
7. **Incomplete Testing** - Test thoroughly before submission

### Timeline Expectations
- Build processing: 30 minutes to several hours
- App review: 24-48 hours typically (can be longer)
- First submission often takes longer
- Re-submissions after fixes: Usually faster

### After Approval
- [ ] App will be available immediately (if you set it to auto-release)
- [ ] Or you can manually release it
- [ ] Monitor reviews and ratings
- [ ] Respond to user feedback
- [ ] Plan for updates

## 🔧 Quick Commands

### Check current build settings:
```bash
# In Xcode, check:
# - Product → Scheme → Edit Scheme → Archive
# - Project Settings → General → Identity
# - Project Settings → Signing & Capabilities
```

### Increment build number:
In Xcode: Project Settings → General → Build → Increment

### Create archive:
1. Select "Any iOS Device" in device selector
2. Product → Archive
3. Wait for archive to complete
4. Click "Distribute App"

## 📞 Resources
- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [App Store Connect Help](https://help.apple.com/app-store-connect/)
- [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)

