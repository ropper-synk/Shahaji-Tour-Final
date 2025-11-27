// Razorpay Configuration
module.exports = {
  razorpay: {
    keyId: process.env.RAZORPAY_KEY_ID || 'rzp_test_RcWp6PyJKRbdNa',
    keySecret: process.env.RAZORPAY_KEY_SECRET || '5lDnS6QH4a15StBJIlIeFGfX',
  },
  // Test card details for testing
  testCards: {
    success: {
      number: '4111 1111 1111 1111',
      cvv: '123',
      expiry: 'Any future date',
    },
    failure: {
      number: '4111 1111 1111 1234',
      cvv: '123',
      expiry: 'Any future date',
    }
  }
};

