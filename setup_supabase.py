#!/usr/bin/env python3
"""
Supabase LMS Database Setup Script
This script helps automate the setup process for your LMS database
"""

import os
import sys
import requests
import json
from typing import Dict, Any

class SupabaseSetup:
    def __init__(self, project_url: str, anon_key: str):
        self.project_url = project_url.rstrip('/')
        self.anon_key = anon_key
        self.headers = {
            'apikey': anon_key,
            'Authorization': f'Bearer {anon_key}',
            'Content-Type': 'application/json',
            'Prefer': 'return=minimal'
        }
    
    def test_connection(self) -> bool:
        """Test basic connection to Supabase"""
        try:
            response = requests.get(
                f"{self.project_url}/rest/v1/",
                headers=self.headers,
                timeout=10
            )
            if response.status_code == 200:
                print("✅ Connection to Supabase successful!")
                return True
            else:
                print(f"❌ Connection failed with status: {response.status_code}")
                return False
        except Exception as e:
            print(f"❌ Connection error: {e}")
            return False
    
    def create_storage_buckets(self) -> bool:
        """Create storage buckets for the LMS"""
        buckets = [
            'profile-pictures',
            'assignment-files', 
            'course-materials',
            'submission-files'
        ]
        
        print("\n📁 Creating storage buckets...")
        
        for bucket in buckets:
            try:
                # Note: Storage bucket creation via REST API is limited
                # You'll need to create these manually in the Supabase dashboard
                print(f"ℹ️  Please create bucket '{bucket}' manually in Supabase dashboard")
                print(f"   - Go to Storage > New Bucket")
                print(f"   - Name: {bucket}")
                print(f"   - Public: Yes (RLS policies handle access control)")
            except Exception as e:
                print(f"⚠️  Warning for bucket {bucket}: {e}")
        
        return True
    
    def check_database_tables(self) -> bool:
        """Check if database tables exist"""
        print("\n🔍 Checking database tables...")
        
        tables = [
            'users', 'courses', 'enrollments', 'assignments',
            'submissions', 'grades', 'chat_conversations',
            'chat_participants', 'chat_messages', 'notifications',
            'course_materials', 'attendance'
        ]
        
        existing_tables = []
        missing_tables = []
        
        for table in tables:
            try:
                response = requests.get(
                    f"{self.project_url}/rest/v1/{table}?select=id&limit=1",
                    headers=self.headers,
                    timeout=10
                )
                
                if response.status_code == 200:
                    existing_tables.append(table)
                    print(f"✅ Table '{table}' exists")
                else:
                    missing_tables.append(table)
                    print(f"❌ Table '{table}' missing (status: {response.status_code})")
                    
            except Exception as e:
                missing_tables.append(table)
                print(f"❌ Error checking table '{table}': {e}")
        
        if missing_tables:
            print(f"\n⚠️  Missing tables: {', '.join(missing_tables)}")
            print("   Please run the SQL script in Supabase SQL Editor")
            return False
        else:
            print("\n✅ All database tables exist!")
            return True
    
    def run_setup(self):
        """Run the complete setup process"""
        print("🚀 Starting Supabase LMS Setup...")
        print(f"📍 Project URL: {self.project_url}")
        
        # Test connection
        if not self.test_connection():
            print("\n❌ Setup failed: Cannot connect to Supabase")
            return False
        
        # Create storage buckets
        self.create_storage_buckets()
        
        # Check database tables
        if not self.check_database_tables():
            print("\n⚠️  Database setup incomplete")
            print("   Please run the SQL script in Supabase SQL Editor")
            return False
        
        print("\n🎉 Setup completed successfully!")
        print("\n📋 Next steps:")
        print("1. Run the SQL script in Supabase SQL Editor")
        print("2. Create storage buckets manually")
        print("3. Test your Flutter app")
        
        return True

def main():
    print("🔧 Supabase LMS Database Setup")
    print("=" * 40)
    
    # Get configuration from environment or user input
    project_url = os.getenv('SUPABASE_URL')
    anon_key = os.getenv('SUPABASE_ANON_KEY')
    
    if not project_url or not anon_key:
        print("Please set environment variables:")
        print("export SUPABASE_URL='your_project_url'")
        print("export SUPABASE_ANON_KEY='your_anon_key'")
        print("\nOr enter them manually:")
        
        project_url = input("Supabase Project URL: ").strip()
        anon_key = input("Supabase Anon Key: ").strip()
        
        if not project_url or not anon_key:
            print("❌ Invalid configuration")
            sys.exit(1)
    
    # Run setup
    setup = SupabaseSetup(project_url, anon_key)
    success = setup.run_setup()
    
    if success:
        print("\n✅ Setup completed successfully!")
        sys.exit(0)
    else:
        print("\n❌ Setup failed!")
        sys.exit(1)

if __name__ == "__main__":
    main()
