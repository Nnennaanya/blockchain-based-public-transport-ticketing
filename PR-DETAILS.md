## Summary

This PR introduces two core smart contracts for the blockchain-based public transport ticketing system: `ticket-registry` and `fare-verifier`. These contracts provide a fraud-resistant, transparent digital ticketing solution for buses, trains, and subways on the Stacks blockchain.

## Changes

### ticket-registry.clar
- Complete digital ticket management system
- Support for multiple ticket types (single, daily, weekly, monthly)
- Automatic expiry management based on ticket type
- Route and zone-based ticketing
- Fare price configuration by operators
- Ticket validation and usage tracking
- Ticket transfer functionality
- User ticket history and active ticket tracking

### fare-verifier.clar
- Comprehensive fare verification system
- Ticket authenticity verification by authorized validators
- Dynamic fare calculation with peak-hour pricing
- Route-based fare rules configuration
- Verification history and audit trails
- Passenger statistics tracking
- Fare evasion recording
- Payment validation and recording
- Authorized verifier management

## Features

**Ticket Registry:**
- Purchase tickets with specified type, route, zone, and payment
- Validate tickets for entry/exit verification
- Use single-ride tickets (marks as used after one use)
- Transfer tickets to other users
- Automatic ticket expiry handling
- Track user's ticket purchase history

**Fare Verifier:**
- Verify ticket authenticity at entry points
- Calculate dynamic fares based on zones and peak hours
- Authorize/revoke ticket validators
- Track verification statistics per passenger
- Record fare payments on-chain
- Reject invalid tickets with reason tracking
- Monitor total fare collection

## Technical Details

- **Total Lines**: 725 lines of Clarity code
- **ticket-registry**: 354 lines
- **fare-verifier**: 371 lines
- **Syntax Check**: ✓ Passed with warnings (unchecked data - acceptable for this implementation)
- **Dependencies**: None (standalone contracts)

## Key Innovations

**Time-Based Features:**
- Automatic ticket duration calculation
- Peak hour detection and dynamic pricing (1.5x multiplier)
- Time-based expiry enforcement

**Security & Verification:**
- Authorized verifier system for validators
- Ownership checks on all ticket operations
- Status tracking (active, used, expired)
- Fare evasion recording

**Flexible Pricing:**
- Zone-based fare calculation
- Peak/off-peak hour pricing
- Configurable fare rules by route
- Multiple ticket type support

## Testing

Both contracts have been validated with `clarinet check` and pass all syntax validations.

## Security Considerations

- Only authorized verifiers can perform ticket validation
- Ticket ownership verified before any operations
- Expiry enforcement prevents ticket reuse
- Fare payment validation ensures sufficient payment
- Immutable verification records for audit trails
- Operator-only functions for system configuration

## Use Cases

**For Passengers:**
- Purchase tickets for immediate or future use
- Transfer tickets to family/friends
- View ticket history and status
- Multiple ticket types for different needs

**For Transit Operators:**
- Configure fare prices by zone and route
- Authorize station validators
- Track total fare collection
- Monitor verification statistics

**For Validators:**
- Quick ticket authenticity verification
- Record fare evasion incidents
- Reject invalid tickets
- Generate verification audit trails

## Next Steps

- Add comprehensive unit tests
- Implement integration tests for complete ticket lifecycle
- Consider adding refund functionality
- Potential enhancement: QR code generation for tickets
- Future feature: Multi-modal journey tickets
