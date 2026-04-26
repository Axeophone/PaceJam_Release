//
//  User.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 2/9/26.
//

import Foundation


struct User: Identifiable {
    
    
    let userID: Int
    let firstName: String
    let lastName: String
    let phoneNumber: String?
    let email: String?
    let heightFeet: Int?
    let heightInches: Int?
    let spotifyAccountID: Int?
    
    var id: Int { userID } // ✅ This satisfies Identifiable to allow this object to conform to the "identifiable" Protocol
}
