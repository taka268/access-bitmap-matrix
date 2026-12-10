// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Access Bitmap Matrix
/// @notice Stores 256 independent permission bits for every address.
/// @dev Each account maps to a single uint256. Bit N is set when the account is
///      allowed to perform action N. Grants and revocations are event logged so
///      off-chain indexers can rebuild the matrix without archive state.
contract AccessMatrix {
    /// @notice Emitted when a single bit is granted to an account.
    event BitGranted(address indexed account, uint8 indexed bit, address indexed operator);

    /// @notice Emitted when a single bit is revoked from an account.
    event BitRevoked(address indexed account, uint8 indexed bit, address indexed operator);

    /// @notice Emitted when a whole mask is granted in one call.
    event MaskGranted(address indexed account, uint256 mask, address indexed operator);

    /// @notice Emitted when a whole mask is revoked in one call.
    event MaskRevoked(address indexed account, uint256 mask, address indexed operator);

    /// @notice Emitted when ownership of the matrix is handed over.
    event OwnerChanged(address indexed previousOwner, address indexed newOwner);

    /// @notice Thrown when an address argument is the zero address.
    error ZeroAddress();

    /// @notice Thrown when a caller is not the owner.
    error NotOwner(address caller);

    /// @notice Thrown when batch arguments have different lengths.
    error LengthMismatch(uint256 accounts, uint256 bits);

    /// @notice Thrown when a mask argument is zero.
    error EmptyMask();

    /// @notice Owner allowed to grant and revoke bits.
    address public owner;

    /// @dev account => 256-bit permission bitmap.
    mapping(address => uint256) private _matrix;

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    /// @param initialOwner address that may administer the matrix.
    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert ZeroAddress();
        owner = initialOwner;
        emit OwnerChanged(address(0), initialOwner);
    }

    /// @notice Grant a single permission bit to an account.
    /// @param account account receiving the bit.
    /// @param bit bit index in the range 0..255.
    function allow(address account, uint8 bit) external onlyOwner {
        _checkAccount(account);
        _matrix[account] |= (uint256(1) << bit);
        emit BitGranted(account, bit, msg.sender);
    }

    /// @notice Grant every bit present in `mask` to an account.
    /// @param account account receiving the bits.
    /// @param mask 256-bit mask of bits to set.
    function allowMask(address account, uint256 mask) external onlyOwner {
        _checkAccount(account);
        if (mask == 0) revert EmptyMask();
        _matrix[account] |= mask;
        emit MaskGranted(account, mask, msg.sender);
    }

    /// @notice Grant one bit per account in a single transaction.
    /// @param accounts accounts receiving a bit each.
    /// @param bits bit index paired with each account.
    function allowBatch(address[] calldata accounts, uint8[] calldata bits) external onlyOwner {
        if (accounts.length != bits.length) revert LengthMismatch(accounts.length, bits.length);
        for (uint256 i = 0; i < accounts.length; ++i) {
            address account = accounts[i];
            uint8 bit = bits[i];
            _checkAccount(account);
            _matrix[account] |= (uint256(1) << bit);
            emit BitGranted(account, bit, msg.sender);
        }
    }

    /// @notice Revoke a single permission bit from an account.
    /// @param account account losing the bit.
    /// @param bit bit index in the range 0..255.
    function deny(address account, uint8 bit) external onlyOwner {
        _checkAccount(account);
        _matrix[account] &= ~(uint256(1) << bit);
        emit BitRevoked(account, bit, msg.sender);
    }

    /// @notice Revoke every bit present in `mask`.
    /// @param account account losing the bits.
    /// @param mask 256-bit mask of bits to clear.
    function denyMask(address account, uint256 mask) external onlyOwner {
        _checkAccount(account);
        if (mask == 0) revert EmptyMask();
        _matrix[account] &= ~mask;
        emit MaskRevoked(account, mask, msg.sender);
    }

    /// @notice Clear every bit held by an account.
    /// @param account account whose slot is zeroed.
    function reset(address account) external onlyOwner {
        _checkAccount(account);
        uint256 previous = _matrix[account];
        _matrix[account] = 0;
        emit MaskRevoked(account, previous, msg.sender);
    }

    /// @notice Returns true when `account` holds `bit`.
    /// @param account account under inspection.
    /// @param bit bit index in the range 0..255.
    function can(address account, uint8 bit) public view returns (bool) {
        return (_matrix[account] & (uint256(1) << bit)) != 0;
    }

    /// @notice Returns true when `account` holds every bit in `mask`.
    /// @param account account under inspection.
    /// @param mask 256-bit mask that must be fully covered.
    function canAll(address account, uint256 mask) external view returns (bool) {
        return mask != 0 && (_matrix[account] & mask) == mask;
    }

    /// @notice Returns true when `account` holds at least one bit in `mask`.
    /// @param account account under inspection.
    /// @param mask 256-bit mask with at least one interesting bit.
    function canAny(address account, uint256 mask) external view returns (bool) {
        return (_matrix[account] & mask) != 0;
    }

    /// @notice Full 256-bit bitmap for an account.
    /// @param account account under inspection.
    function bitmapOf(address account) external view returns (uint256) {
        return _matrix[account];
    }

    /// @notice Number of bits currently held by an account.
    /// @param account account under inspection.
    function grantCount(address account) external view returns (uint256) {
        return _popcount(_matrix[account]);
    }

    /// @notice Intersection of two accounts' bitmaps.
    /// @param left first account.
    /// @param right second account.
    function sharedBits(address left, address right) external view returns (uint256) {
        return _matrix[left] & _matrix[right];
    }

    /// @notice Hand ownership of the matrix to a new address.
    /// @param newOwner address that will administer the matrix.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnerChanged(owner, newOwner);
        owner = newOwner;
    }

    /// @dev Reject the zero address before mutating state.
    function _checkAccount(address account) private pure {
        if (account == address(0)) revert ZeroAddress();
    }

    /// @dev Kernighan popcount over the 256-bit word.
    function _popcount(uint256 value) private pure returns (uint256 count) {
        while (value != 0) {
            value &= value - 1;
            ++count;
        }
    }
}
