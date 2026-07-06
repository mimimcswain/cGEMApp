//
//  ProfileView.swift
//  cGEM
//
//  Created by Madeleine McSwain on 6/30/26.
//


import SwiftUI

struct ProfileView: View {

    @AppStorage("fullName") private var fullName = ""
    @AppStorage("email") private var email = ""

    var body: some View {
        Form {

            Section("Profile") {

                TextField("Full Name", text: $fullName)
                    .textContentType(.name)

                TextField("Email", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .navigationTitle("Profile")
    }
}