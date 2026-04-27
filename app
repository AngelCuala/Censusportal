# from flask import Flask, render_template, redirect, url_for, request, session, flash, json
# import mysql.connector
# from werkzeug.security import check_password_hash, generate_password_hash
# import random
# import smtplib
# from datetime import datetime, timedelta
# from email.mime.text import MIMEText
# from email.mime.multipart import MIMEMultipart
# from flask_mail import Mail, Message
# import uuid
# from flask import Flask, request, jsonify, session
# from datetime import datetime


# from supabase import create_client, Client

# SUPABASE_URL = r"https://dylkcpoqrhpnexcmqlqy.supabase.co/"  # your actual URL
# SUPABASE_KEY = r"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR5bGtjcG9xcmhwbmV4Y21xbHF5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjUzNDA0MTYsImV4cCI6MjA4MDkxNjQxNn0.y0G6hNgMj-7hiLrMumhwxe74pZxMZ7oU-qbU2S8aWoI"                  # your actual anon key

# supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)


# app = Flask(__name__)
# app.secret_key = "supersecretkey"


# # -------------------------
# # DATABASE CONNECTION
# # -------------------------
# # def get_db_connection():
# #     conn = mysql.connector.connect(
# #         host='localhost',
# #         user='root',
# #         password='angel_cuala15',
# #         database='Accounts'
# #     )
# #     return conn

# # -------------------------
# # HOME REDIRECT
# # -------------------------
# @app.route('/')
# def home():
#     return redirect(url_for('login'))

# # -------------------------
# # Flask-Mail config
# # -------------------------

# app.config['MAIL_SERVER'] = 'smtp.gmail.com'
# app.config['MAIL_PORT'] = 587
# app.config['MAIL_USE_TLS'] = True
# app.config['MAIL_USERNAME'] = 'angelcuala9009@gmail.com'
# app.config['MAIL_PASSWORD'] = 'ebjd ztju effv yvqu'  # use App Password
# mail = Mail(app)

# #-----------------------------LOGIN-------------------------------------
# @app.route('/login', methods=['GET', 'POST'])
# def login():
#     if request.method == 'POST':
#         email = request.form.get('email')
#         password = request.form.get('password')

#         if not email or not password:
#             flash("Please fill in all fields.", "error")
#             return redirect(url_for('login'))

#         # Fetch user from Supabase safely
#         try:
#             result = supabase.table("users").select("*").eq("email", email).execute()
#             users = result.data
#         except Exception as e:
#             flash(f"Database error: {e}", "error")
#             return redirect(url_for('login'))

#         if not users:
#             flash("Incorrect email or password.", "error")
#             return redirect(url_for('login'))

#         user = users[0]

#         # Verify password
#         if not user.get('password') or not check_password_hash(user['password'], password):
#             flash("Incorrect email or password.", "error")
#             return redirect(url_for('login'))

#         # Normalize role and status for safety
#         role = str(user.get('role', '')).lower()
#         status = str(user.get('status', '')).lower()

#         if status != 'active':
#             flash("Your account is still pending approval.", "error")
#             return redirect(url_for('login'))

#         # Admin login → OTP flow
#         if role == 'admin':
#             otp_code = str(random.randint(100000, 999999))
#             expires_at = (datetime.utcnow() + timedelta(minutes=5)).isoformat()

#             try:
#                 # Save OTP in Supabase
#                 supabase.table("admin_otp").insert({
#                     "admin_id": user['id'],
#                     "otp_code": otp_code,
#                     "expires_at": expires_at,
#                     "is_used": False
#                 }).execute()

#                 # Send OTP via email
#                 msg = Message(
#                     "Your Admin OTP",
#                     sender=app.config['MAIL_USERNAME'],
#                     recipients=[email]
#                 )
#                 msg.body = f"Your OTP is {otp_code}. It expires in 5 minutes."
#                 mail.send(msg)
#             except Exception as e:
#                 flash(f"Could not send OTP email: {e}", "warning")

#             session['pending_admin_id'] = user['id']
#             return redirect(url_for('verify_admin_otp'))

#         # Staff login → save session
#         if role == 'staff':
#             session['user'] = {
#                 "id": user['id'],
#                 "first_name": user['first_name'],
#                 "email": user['email'],
#                 "role": user['role']
#             }

#             flash("Login successful!", "success")
#             return redirect(url_for('dashboard_staff'))

#         # Allow all roles to login if needed (optional)
#         flash("Login successful!", "success")
#         session['user'] = {
#             "id": user['id'],
#             "first_name": user['first_name'],
#             "email": user['email'],
#             "role": user['role']
#         }
#         return redirect(url_for('dashboard_staff'))

#     return render_template('auth.html', mode='login')


# #-------------Pending------------

# # @app.route('/pending_users')
# # def pending_users():
# #     # Access control
# #     if 'user' not in session or session.get('role') != 'admin':
# #         flash("Access denied.", "error")
# #         return redirect(url_for('login'))

# #     # --- Supabase query ---
# #     response = (
# #         supabase
# #         .table("users")
# #         .select("*")
# #         .eq("status", "pending")
# #         .execute()
# #     )

# #     pending = response.data  # Supabase returns list of rows

# #     return render_template('Admin_Account/pending_users.html', users=pending)

# #-------------------------SIGN UP --------------------------------

# @app.route('/signup', methods=['GET', 'POST'])
# def signup():
#     if request.method == 'POST':
#         fname = request.form.get('fname').strip()
#         mname = request.form.get('mname').strip()
#         lname = request.form.get('lname').strip()
#         email = request.form.get('email').strip()
#         password = request.form.get('password')

#         if not fname or not lname or not email or not password:
#             flash("Please fill in all required fields.", "error")
#             return redirect(url_for('signup'))

#         # Hash password
#         hashed = generate_password_hash(password)

#         # Check existing email
#         existing = supabase.table("users").select("*").eq("email", email).execute()
#         if existing.data:
#             flash("Email already exists.", "error")
#             return redirect(url_for('signup'))

#         # Insert new user
#         supabase.table("users").insert({
#             "first_name": fname,
#             "middle_name": mname,
#             "last_name": lname,
#             "email": email,
#             "password": hashed,
#             "role": "staff",
#             "status": "pending"
#         }).execute()

#         flash("Account created successfully! Wait for admin approval.", "success")
#         return redirect(url_for('login'))

#     return render_template('auth.html', mode='signup')

# #---------------
# # ADMIN LOGIN
# #---------------
# @app.route('/admin_login', methods=['GET', 'POST'])
# def admin_login():
#     if request.method == 'POST':
#         email = request.form.get('email')
#         password = request.form.get('password')

#         # -----------------------
#         # Fetch admin from Supabase
#         # -----------------------
#         response = supabase.table("users") \
#             .select("*") \
#             .eq("email", email) \
#             .eq("role", "admin") \
#             .execute()

#         admin = response.data[0] if response.data else None

#         if not admin:
#             flash("Admin not found", "error")
#             return redirect(url_for('admin_login'))

#         # Password check
#         if not check_password_hash(admin['password'], password):
#             flash("Incorrect password", "error")
#             return redirect(url_for('admin_login'))

#         # Save admin session for OTP step
#         # Login success → Save in session
#             session['user'] = {
#                 "id": user['id'],
#                 "first_name": user['first_name'],
#                 "email": user['email'],
#                 "role": user['role']
#             }

#         session['pending_admin_id'] = admin['id']

#         # -----------------------
#         # Generate OTP
#         # -----------------------
#         otp = str(random.randint(100000, 999999))
#         expires_at = (datetime.now() + timedelta(minutes=5)).isoformat()

#         # Store OTP in Supabase
#         supabase.table("admin_otp").insert({
#             "admin_id": admin['id'],
#             "otp_code": otp,
#             "expires_at": expires_at,
#             "is_used": False
#         }).execute()

#         # Send OTP
#         send_admin_otp(admin['email'], otp)

#         return redirect(url_for('verify_admin_otp'))

#     return render_template('Admin_Account/admin_login.html')

# #------------------------Send admin otp----------------------------------
# def send_admin_otp(to_email, otp):
#     sender = "angelcuala9009@gmail.com"
#     sender_password = "epxe tolj gzvz zbgx"  # App Password
#     subject = "Admin OTP Verification"
#     body = f"Your admin login OTP is: {otp}"

#     msg = MIMEMultipart()
#     msg["From"] = sender
#     msg["To"] = to_email
#     msg["Subject"] = subject
#     msg.attach(MIMEText(body, "plain"))

#     try:
#         server = smtplib.SMTP("smtp.gmail.com", 587)
#         server.starttls()
#         server.login(sender, sender_password)
#         server.send_message(msg)
#         server.quit()
#         print("OTP sent successfully!")
#     except Exception as e:
#         print("Email error:", e)

# #--------------------------VERIFY OTP----------------------------------

# @app.route('/verify_admin_otp', methods=['GET', 'POST'])
# def verify_admin_otp():
#     if 'pending_admin_id' not in session:
#         flash("Please login first.", "error")
#         return redirect(url_for('login'))

#     admin_id = session['pending_admin_id']
#     admin_data = supabase.table("users").select("*").eq("id", admin_id).execute().data[0]

#     if request.method == 'POST':
#         entered_otp = request.form.get('otp')
#         otp_result = supabase.table("admin_otp") \
#             .select("*") \
#             .eq("admin_id", admin_id) \
#             .eq("otp_code", entered_otp) \
#             .eq("is_used", False) \
#             .order("id", desc=True).limit(1).execute()

#         otp_row = otp_result.data[0] if otp_result.data else None

#         if not otp_row or datetime.utcnow() > datetime.fromisoformat(otp_row['expires_at']):
#             flash("Invalid or expired OTP", "error")
#             return redirect(url_for('verify_admin_otp'))

#         # Mark OTP as used
#         supabase.table("admin_otp").update({"is_used": True}).eq("id", otp_row['id']).execute()

#         # Admin session
#         session['user'] = {
#             "id": admin_data['id'],
#             "first_name": admin_data['first_name'],
#             "email": admin_data['email'],
#             "role": "admin"
#         }
#         session.pop('pending_admin_id', None)

#         flash("Admin login successful!", "success")
#         return redirect(url_for('dashboard_admin'))

#     return render_template('verify_admin_otp.html', email=admin_data['email'])


# #----------------------------Resend OTP ------------------------------------
# @app.route('/resend_admin_otp', methods=['POST'])
# def resend_admin_otp():
#     if 'pending_admin_id' not in session:
#         flash("Please login first.", "error")
#         return redirect(url_for('admin_login'))

#     admin_id = session['pending_admin_id']

#     # -------------------------
#     # Get admin email from SUPABASE
#     # -------------------------
#     admin_res = supabase.table("users").select("email").eq("id", admin_id).execute()

#     if not admin_res.data:
#         flash("Admin not found.", "error")
#         return redirect(url_for('admin_login'))

#     admin_email = admin_res.data[0]['email']

#     # -------------------------
#     # Generate new OTP
#     # -------------------------
#     otp = str(random.randint(100000, 999999))
#     expires_at = (datetime.now() + timedelta(minutes=5)).isoformat()

#     # Store OTP in Supabase
#     supabase.table("admin_otp").insert({
#         "admin_id": admin_id,
#         "otp_code": otp,
#         "expires_at": expires_at,
#         "is_used": False
#     }).execute()

#     # -------------------------
#     # Send OTP email
#     # -------------------------
#     send_admin_otp(admin_email, otp)

#     flash("A new OTP has been sent to your email.", "info")
#     return redirect(url_for('verify_admin_otp'))


# #------------------------------USER LIST-------------------------------
# @app.route('/pending_users')
# def pending_users():
#     # Access control
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     # Query Supabase for pending users
#     response = (
#         supabase
#         .table("users")
#         .select("*")
#         .eq("status", "pending")
#         .execute()
#     )

#     pending_users = response.data  # List of rows

#     return render_template(
#         'Admin_Account/pending_users.html',
#         users=pending_users
#     )
# #-------------------------APPROVE USER---------------------------
# @app.route('/approve_user/<int:user_id>')
# def approve_user(user_id):
#     # Access control
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     # Update user status in Supabase
#     response = (
#         supabase
#         .table("users")
#         .update({
#             "status": "approved",
#             "approved_at": datetime.utcnow().isoformat()  # Supabase accepts ISO timestamp
#         })
#         .eq("id", user_id)
#         .execute()
#     )

#     flash("User approved successfully!", "success")
#     return redirect(url_for('pending_users'))


# # -------------------------
# # DASHBOARD Admin
# # -------------------------
# @app.route('/admin/dashboard')
# def dashboard_admin():
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     # ---------------------------
#     # Fetch logged-in admin info
#     # ---------------------------
#     user_email = session.get('user')

#     user_res = (
#         supabase
#         .table("users")
#         .select("*")
#         .eq("email", user_email)
#         .single()
#         .execute()
#     )
#     user = user_res.data

#     # ---------------------------
#     # Total Residents
#     # ---------------------------
#     residents_res = (
#         supabase
#         .table("respondents")
#         .select("id", count="exact")
#         .execute()
#     )
#     total_residents = residents_res.count

#     # ---------------------------
#     # Total Forms Created
#     # ---------------------------
#     forms_res = (
#         supabase
#         .table("forms")
#         .select("id", count="exact")
#         .execute()
#     )
#     total_forms = forms_res.count

#     # ---------------------------
#     # Active Teams
#     # ---------------------------
#     teams_res = (
#         supabase
#         .table("teams")
#         .select("id", count="exact")
#         .execute()
#     )
#     active_teams = teams_res.count

#     # ---------------------------
#     # Response Rate
#     # ---------------------------
#     total_submissions = total_residents
#     response_rate = round((total_submissions / total_forms * 100) if total_forms else 0, 2)

#     # ---------------------------
#     # Sex Distribution
#     # ---------------------------
#     sex_res = (
#         supabase
#         .table("respondents")
#         .select("sex")
#         .execute()
#     )
#     sex_data = {}
#     for row in sex_res.data:
#         sex = row["sex"]
#         sex_data[sex] = sex_data.get(sex, 0) + 1
#     sex_data = [{"sex": k, "count": v} for k, v in sex_data.items()]

#     # ---------------------------
#     # Employment Status Distribution
#     # ---------------------------
#     emp_res = (
#         supabase
#         .table("respondents")
#         .select("employment_status")
#         .execute()
#     )
#     employment_data = {}
#     for row in emp_res.data:
#         stat = row["employment_status"]
#         employment_data[stat] = employment_data.get(stat, 0) + 1
#     employment_data = [{"employment_status": k, "count": v} for k, v in employment_data.items()]

#     # ---------------------------
#     # Age Distribution
#     # ---------------------------
#     age_res = (
#         supabase
#         .table("respondents")
#         .select("age")
#         .execute()
#     )

#     ages = [r["age"] for r in age_res.data]

#     age_data = {
#         "age_0_17": sum(1 for a in ages if 0 <= a <= 17),
#         "age_18_30": sum(1 for a in ages if 18 <= a <= 30),
#         "age_31_45": sum(1 for a in ages if 31 <= a <= 45),
#         "age_46_60": sum(1 for a in ages if 46 <= a <= 60),
#         "age_61_plus": sum(1 for a in ages if a >= 61),
#     }

#     # ---------------------------
#     # Recent 10 Activities
#     # ---------------------------
#     activities_res = (
#         supabase
#         .table("team_activities")
#         .select("*, users(first_name, last_name)")
#         .order("timestamp", desc=True)
#         .limit(10)
#         .execute()
#     )

#     recent_activities = activities_res.data

#     # ---------------------------
#     # Render Template
#     # ---------------------------
#     return render_template(
#         'Admin_Account/dashboard_admin.html',
#         user=user,
#         total_residents=total_residents,
#         total_forms=total_forms,
#         active_teams=active_teams,
#         response_rate=response_rate,
#         sex_data=sex_data,
#         employment_data=employment_data,
#         age_data=age_data,
#         recent_activities=recent_activities
#     )

# def log_activity(user_id, action):
#     supabase.table("team_activities").insert({
#         "user_id": user_id,
#         "action": action,
#         "timestamp": datetime.utcnow().isoformat()
#     }).execute()

# # -----------------DASHBOARD Staff-----------------------
# @app.route('/dashboard_staff')
# def dashboard_staff():
#     user_session = session.get('user')

#     # Access control
#     if not user_session or user_session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     user_id = user_session['id']

#     # ---------------------------
#     # Fetch full user info
#     # ---------------------------
#     try:
#         user_res = (
#             supabase
#             .table("users")
#             .select("*")
#             .eq("id", user_id)
#             .single()
#             .execute()
#         )
#         user = user_res.data
#     except Exception as e:
#         flash(f"Could not fetch user info: {e}", "error")
#         return redirect(url_for('login'))

#     # ---------------------------
#     # Count completed forms
#     # ---------------------------
#     try:
#         completed_res = (
#             supabase
#             .table("submitted_forms")
#             .select("id", count="exact")
#             .eq("user_id", user_id)
#             .eq("status", "completed")
#             .execute()
#         )
#         completed_count = completed_res.count if completed_res.count else 0
#     except Exception as e:
#         flash(f"Error fetching submitted forms: {e}", "warning")
#         completed_count = 0

#     # ---------------------------
#     # Count teams this staff belongs to
#     # ---------------------------
#     try:
#         teams_res = (
#             supabase
#             .table("team_members")
#             .select("id", count="exact")
#             .eq("user_id", user_id)
#             .execute()
#         )
#         team_count = teams_res.count if teams_res.count else 0
#     except Exception as e:
#         flash(f"Error fetching team info: {e}", "warning")
#         team_count = 0

#     # ---------------------------
#     # Recent 10 activities
#     # ---------------------------
#     try:
#         logs_res = (
#             supabase
#             .table("team_activities")
#             .select("*")
#             .eq("user_id", user_id)
#             .order("timestamp", desc=True)
#             .limit(10)
#             .execute()
#         )
#         recent_logs = []
#         for row in logs_res.data:
#             row["details"] = row.get("item_name")
#             recent_logs.append(row)
#     except Exception as e:
#         flash(f"Error fetching recent activities: {e}", "warning")
#         recent_logs = []

#     # ---------------------------
#     # Render template
#     # ---------------------------
#     return render_template(
#         "Staff_Account/dashboard_staff.html",
#         user=user,
#         completed_count=completed_count,
#         team_count=team_count,
#         recent_logs=recent_logs
#     )


# # -------------------------
# # PROFILE PAGE
# # -------------------------
# @app.route('/profile')
# def profile():
#     if 'user' not in session:
#         flash("Please log in first.", "error")
#         return redirect(url_for('login'))

#     user_id = session['user']['id']  # get user id from session

#     # Fetch user data from Supabase
#     user_res = (
#         supabase
#         .table("users")
#         .select("*")
#         .eq("id", user_id)
#         .single()   # fetch only one row
#         .execute()
#     )

#     user = user_res.data

#     if not user:
#         flash("User not found.", "error")
#         return redirect(url_for('login'))

#     return render_template('Admin_Account/profile.html', user=user)

# #------------------EDIT PROFILE----------------------

# @app.route('/edit_profile', methods=['GET', 'POST'])
# def edit_profile():
#     if 'user' not in session:
#         flash("Please log in first.", "error")
#         return redirect(url_for('login'))

#     user_id = session['user']['id']  # Get user id from session

#     # Fetch the user info from Supabase
#     user_res = (
#         supabase
#         .table("users")
#         .select("*")
#         .eq("id", user_id)
#         .single()
#         .execute()
#     )
#     user = user_res.data

#     if not user:
#         flash("User not found.", "error")
#         return redirect(url_for('login'))

#     if request.method == 'POST':
#         # Get updated form data
#         first_name = request.form.get('first_name')
#         middle_name = request.form.get('middle_name')
#         last_name = request.form.get('last_name')
#         email = request.form.get('email')

#         # Update the user in Supabase
#         update_res = (
#             supabase
#             .table("users")
#             .update({
#                 "first_name": first_name,
#                 "middle_name": middle_name,
#                 "last_name": last_name,
#                 "email": email
#             })
#             .eq("id", user_id)
#             .execute()
#         )

#         if update_res.status_code == 200:
#             # Update session data to reflect changes
#             session['user'].update({
#                 "first_name": first_name,
#                 "middle_name": middle_name,
#                 "last_name": last_name,
#                 "email": email
#             })
#             flash("Profile updated successfully!", "success")
#             return redirect(url_for('profile'))
#         else:
#             flash("Failed to update profile.", "error")
#             return redirect(url_for('edit_profile'))

#     # Render the edit profile template
#     return render_template('Admin_Account/edit_profile.html', user=user)

# #---------------------EDIT PROFILE--------------------------
# @app.route('/edit_profile_staff', methods=['GET', 'POST'])
# def edit_profile_staff():
#     if 'user' not in session:
#         flash("Please log in first.", "error")
#         return redirect(url_for('login'))

#     user_id = session['user']['id']  # get staff id from session

#     # Fetch the staff user info from Supabase
#     user_res = (
#         supabase
#         .table("users")
#         .select("*")
#         .eq("id", user_id)
#         .single()
#         .execute()
#     )
#     user = user_res.data

#     if not user:
#         flash("Staff user not found.", "error")
#         return redirect(url_for('login'))

#     if request.method == 'POST':
#         # Get updated form data
#         first_name = request.form.get('first_name')
#         middle_name = request.form.get('middle_name')
#         last_name = request.form.get('last_name')
#         email = request.form.get('email')

#         # Update the staff user in Supabase
#         update_res = (
#             supabase
#             .table("users")
#             .update({
#                 "first_name": first_name,
#                 "middle_name": middle_name,
#                 "last_name": last_name,
#                 "email": email
#             })
#             .eq("id", user_id)
#             .execute()
#         )

#         if update_res.status_code == 200:
#             # Update session so templates show new data
#             session['user'].update({
#                 "first_name": first_name,
#                 "middle_name": middle_name,
#                 "last_name": last_name,
#                 "email": email
#             })
#             flash("Profile updated successfully!", "success")
#             return redirect(url_for('dashboard_staff'))
#         else:
#             flash("Failed to update profile.", "error")
#             return redirect(url_for('edit_profile_staff'))

#     # Render the staff edit profile template
#     return render_template('Staff_Account/edit_profile_staff.html', user=user)


# # -------------------------
# # TEAMS PAGES
# # -------------------------

# @app.route('/teams')
# def teams():
#     # Access control
#     if 'user' not in session or session.get('role') != 'admin':
#         return redirect(url_for('login'))

#     # --- Supabase query for all teams ---
#     teams_res = supabase.table("teams").select("*").execute()
#     teams = teams_res.data if teams_res.data else []

#     total_members_set = set()  # to track unique member IDs

#     # Fetch members and leader info for each team
#     for team in teams:
#         # Members
#         members_res = (
#             supabase
#             .table("team_members")
#             .select("user_id, users!inner(id, first_name, last_name, email)")
#             .eq("team_id", team['id'])
#             .execute()
#         )
#         members = []
#         if members_res.data:
#             for m in members_res.data:
#                 member_info = {
#                     "id": m["users"]["id"],
#                     "first_name": m["users"]["first_name"],
#                     "last_name": m["users"]["last_name"],
#                     "email": m["users"]["email"]
#                 }
#                 members.append(member_info)
#                 total_members_set.add(member_info["id"])
#         team['members'] = members
#         team['members_count'] = len(members)

#         # Leader
#         if team.get('leader_id'):
#             leader_res = supabase.table("users").select("first_name, last_name").eq("id", team['leader_id']).single().execute()
#             leader = leader_res.data
#             team['leader_name'] = f"{leader['first_name']} {leader['last_name']}" if leader else "N/A"
#         else:
#             team['leader_name'] = "N/A"

#     # Stats dictionary
#     stats = {
#         'total_teams': len(teams),
#         'total_members': len(total_members_set)
#     }

#     return render_template('Admin_Account/teams.html', teams=teams, stats=stats)

# #--------------------------CREATE TEAM------------------------------

# @app.route('/teams/create', methods=['GET', 'POST'])
# def create_team():
#     # Access control
#     if 'user' not in session or session.get('role') != 'admin':
#         return redirect(url_for('login'))

#     # ===============================
#     # POST — CREATE TEAM
#     # ===============================
#     if request.method == 'POST':
#         try:
#             team_name = request.form['team_name']
#             selected_members = request.form.getlist('members[]')
#             leader_id = request.form['leader']

#             # --------------------------------------
#             # VALIDATION — PREVENT DUPLICATE USERS
#             # --------------------------------------

#             # Get all assigned members
#             assigned_users_res = supabase.table("team_members").select("user_id").execute()
#             assigned_users = {str(row['user_id']) for row in assigned_users_res.data} if assigned_users_res.data else set()

#             # Get all assigned leaders
#             assigned_leaders_res = supabase.table("teams").select("leader_id").not_("leader_id", "is", None).execute()
#             assigned_leaders = {str(row['leader_id']) for row in assigned_leaders_res.data} if assigned_leaders_res.data else set()

#             # Validate members
#             for member_id in selected_members:
#                 if member_id in assigned_users:
#                     flash("One or more selected members already belong to another team.", "error")
#                     return redirect(url_for('create_team'))

#             # Validate leader (cannot already be a member or a leader)
#             if leader_id in assigned_users:
#                 flash("Selected leader is already assigned to another team.", "error")
#                 return redirect(url_for('create_team'))

#             if leader_id in assigned_leaders:
#                 flash("Selected leader already leads another team.", "error")
#                 return redirect(url_for('create_team'))

#             # --------------------------------------
#             # GENERATE TEAM ID
#             # --------------------------------------
#             count_res = supabase.table("teams").select("id", count="exact").execute()
#             count = count_res.count if count_res.count else 0
#             generated_team_id = f"T{count+1:03}"

#             # --------------------------------------
#             # INSERT TEAM
#             # --------------------------------------
#             new_team_res = supabase.table("teams").insert({
#                 "team_id": generated_team_id,
#                 "team_name": team_name,
#                 "leader_id": leader_id
#             }).execute()
            
#             if new_team_res.data:
#                 new_team_db_id = new_team_res.data[0]['id']  # Supabase row ID

#                 # Insert team members
#                 member_inserts = [{"team_id": new_team_db_id, "user_id": int(user_id)} for user_id in selected_members]
#                 supabase.table("team_members").insert(member_inserts).execute()

#             flash("Team created successfully!", "success")
#             return redirect(url_for('teams'))

#         except Exception as e:
#             print("create_team error:", repr(e))
#             flash("An error occurred while creating the team. Check server logs.", "error")
#             return redirect(url_for('create_team'))

#     # ===============================
#     # GET — LOAD CREATE TEAM PAGE
#     # ===============================
#     users_res = supabase.table("users").select("id, first_name, last_name, email").neq("role", "admin").execute()
#     users = users_res.data if users_res.data else []

#     return render_template('Admin_Account/create_team.html', users=users)

# #------------------------------EDIT TEAM---------------------------

# @app.route('/teams/edit/<int:team_id>', methods=['GET', 'POST'])
# def edit_team(team_id):
#     if 'user' not in session or session.get('role') != 'admin':
#         return redirect(url_for('login'))

#     # ===============================
#     # POST — SAVE CHANGES
#     # ===============================
#     if request.method == 'POST':
#         team_name = request.form.get('team_name', '').strip()
#         leader_id = request.form.get('leader') or None
#         member_ids = request.form.getlist('members[]')

#         print("=== POST RECEIVED ===")
#         print("Team name:", team_name)
#         print("Leader:", leader_id)
#         print("Members:", member_ids)

#         # -------------------------------
#         # VALIDATION: PREVENT DUPLICATE MEMBERS & LEADERS
#         # -------------------------------
#         assigned_users_res = (
#             supabase.table("team_members")
#             .select("user_id")
#             .neq("team_id", team_id)
#             .execute()
#         )
#         assigned_users = {str(row['user_id']) for row in assigned_users_res.data} if assigned_users_res.data else set()

#         assigned_leaders_res = (
#             supabase.table("teams")
#             .select("leader_id")
#             .not_("leader_id", "is", None)
#             .neq("id", team_id)
#             .execute()
#         )
#         assigned_leaders = {str(row['leader_id']) for row in assigned_leaders_res.data} if assigned_leaders_res.data else set()

#         # Check member conflicts
#         for user_id in member_ids:
#             if user_id in assigned_users:
#                 flash("One or more selected members already belong to another team.", "error")
#                 return redirect(url_for('edit_team', team_id=team_id))

#         # Check leader conflicts
#         if leader_id and (leader_id in assigned_users or leader_id in assigned_leaders):
#             flash("Selected leader is already assigned to another team.", "error")
#             return redirect(url_for('edit_team', team_id=team_id))

#         # Ensure leader is part of the members list
#         if leader_id and leader_id not in member_ids:
#             member_ids.append(leader_id)

#         # -------------------------------
#         # SAVE CHANGES
#         # -------------------------------
#         try:
#             # Update team
#             supabase.table("teams").update({
#                 "team_name": team_name,
#                 "leader_id": leader_id
#             }).eq("id", team_id).execute()

#             # Delete old members
#             supabase.table("team_members").delete().eq("team_id", team_id).execute()

#             # Insert new members
#             member_inserts = [{"team_id": team_id, "user_id": int(uid)} for uid in member_ids]
#             if member_inserts:
#                 supabase.table("team_members").insert(member_inserts).execute()

#             flash("Team updated successfully!", "success")
#             return redirect(url_for('teams'))

#         except Exception as e:
#             print("ERROR updating team:", repr(e))
#             flash("Save failed. Check server logs.", "error")
#             return redirect(url_for('edit_team', team_id=team_id))

#     # ===============================
#     # GET — LOAD FORM
#     # ===============================
#     team_res = supabase.table("teams").select("*").eq("id", team_id).execute()
#     team = team_res.data[0] if team_res.data else None

#     users_res = supabase.table("users").select("id, first_name, last_name, email").neq("role", "admin").execute()
#     users = users_res.data if users_res.data else []

#     current_members_res = supabase.table("team_members").select("user_id").eq("team_id", team_id).execute()
#     current_member_ids = [row['user_id'] for row in current_members_res.data] if current_members_res.data else []

#     return render_template(
#         'Admin_Account/edit_team.html',
#         team=team,
#         users=users,
#         current_member_ids=current_member_ids
#     )

# #-------------------------- ADD ACCOUNT--------------------------
# @app.route('/teams/add_account')
# def add_account():
#     return render_template('Admin_Account/add_account.html')

# #---------------------------TEAMS STAFF------------------------

# @app.route('/teams_staff')
# def teams_staff():
#     # Require staff role
#     if 'user_id' not in session or session.get('role') != 'staff':
#         return redirect(url_for('login'))

#     user_id = session.get('user_id')

#     # --- FETCH USER INFO FOR SIDEBAR ---
#     user_res = supabase.table("users").select("*").eq("id", user_id).execute()
#     user = user_res.data[0] if user_res.data else None
#     # -----------------------------------

#     # 1. Find team of this staff
#     team_res = (
#         supabase
#         .table("teams")
#         .select("id, team_id, team_name, leader_id")
#         .join("team_members", "teams.id", "team_members.team_id")
#         .eq("team_members.user_id", user_id)
#         .limit(1)
#         .execute()
#     )
#     team = team_res.data[0] if team_res.data else None

#     # Not in a team
#     if not team:
#         return render_template(
#             'Staff_Account/teams_staff.html',
#             user=user,
#             team=None,
#             members=[]
#         )

#     # 2. Get members of that team
#     members_res = (
#         supabase
#         .table("users")
#         .select("id, first_name, last_name, email")
#         .join("team_members", "users.id", "team_members.user_id")
#         .eq("team_members.team_id", team['id'])
#         .execute()
#     )
#     members = members_res.data if members_res.data else []

#     return render_template(
#         'Staff_Account/teams_staff.html',
#         user=user,
#         team=team,
#         members=members
#     )

# #----------------------
# #      Delete Teams
# #----------------------
# @app.route('/delete_team/<int:team_id>', methods=['POST'])
# def delete_team(team_id):
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     deleted_by = session.get('email')

#     # --- Get team info ---
#     team_res = supabase.table("teams").select("*").eq("id", team_id).execute()
#     team = team_res.data[0] if team_res.data else None

#     if not team:
#         flash("Team not found.", "error")
#         return redirect(url_for('teams'))

#     # --- Get team members ---
#     members_res = (
#         supabase
#         .table("users")
#         .select("id, first_name, last_name")
#         .join("team_members", "users.id", "team_members.user_id")
#         .eq("team_members.team_id", team_id)
#         .execute()
#     )
#     members = members_res.data if members_res.data else []
#     members_json = json.dumps(members)

#     # --- Move team to trash ---
#     supabase.table("trash").insert({
#         "item_id": team['id'],
#         "type": "team",
#         "name": team['team_name'],
#         "description": members_json,
#         "deleted_by": deleted_by
#     }).execute()

#     # --- Delete team members ---
#     supabase.table("team_members").delete().eq("team_id", team_id).execute()

#     # --- Delete team itself ---
#     supabase.table("teams").delete().eq("id", team_id).execute()

#     flash("Team moved to Trash Bin!", "success")
#     return redirect(url_for('teams'))


# # -------------------------
# # FORM BUILDER PAGES
# # -------------------------
# # ---------------require role----------------
# def require_role(role):
#     """
#     Check if the current session user has the required role.
#     Returns True if role matches, False otherwise.
#     """
#     user_session = session.get('user')
#     if not user_session:
#         return False
    
#     # Assuming 'user' session dict contains 'role' key from Supabase
#     return user_session.get('role') == role

# # ---------------------FORM BUILDER ADMIN-------------------
# @app.route('/form_builder')
# def form_builder():
#     # Access control
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Fetch forms with creator info
#         response = (
#             supabase
#             .table("forms")
#             .select("*, created_by:users(id, email, first_name, last_name)")
#             .eq("is_archived", False)
#             .order("created_at", desc=True)
#             .execute()
#         )

#         forms = response.data or []

#         return render_template('Admin_Account/form_builder.html', forms=forms)

#     except Exception as e:
#         app.logger.error("Error loading form_builder: %s", e, exc_info=True)
#         flash("An error occurred while loading forms. Check server logs for details.", "error")
#         return render_template('Admin_Account/form_builder.html', forms=[])

# #---------------------EDIT FORM----------------------------

# @app.route('/edit_form/<int:form_id>', methods=['GET', 'POST'])
# def edit_form(form_id):
#     if "user_id" not in session:
#         return redirect(url_for("login"))

#     try:
#         # --- FETCH FORM ---
#         response_form = (
#             supabase
#             .table("forms")
#             .select("*")
#             .eq("id", form_id)
#             .single()
#             .execute()
#         )
#         form = response_form.data

#         if not form:
#             flash("Form not found.", "error")
#             return redirect(url_for("dashboard_staff"))

#         # --- FETCH ASSOCIATED QUESTIONS ---
#         response_questions = (
#             supabase
#             .table("form_questions")
#             .select("*")
#             .eq("form_id", form_id)
#             .order("id", ascending=True)
#             .execute()
#         )
#         questions = response_questions.data or []

#         if request.method == "POST":
#             # Save edits
#             new_title = request.form.get("title")
#             new_description = request.form.get("description")

#             supabase.table("forms").update({
#                 "title": new_title,
#                 "description": new_description
#             }).eq("id", form_id).execute()

#             role = session.get("role")
#             if role == "staff":
#                 return redirect(url_for("dashboard_staff"))
#             elif role == "admin":
#                 return redirect(url_for("dashboard_admin"))
#             elif role == "brgy":
#                 return redirect(url_for("dashboard_brgy"))
#             else:
#                 return redirect(url_for("login"))

#         # Convert form + questions to JSON for template
#         existing_form = {
#             "id": form['id'],
#             "title": form['title'],
#             "description": form['description'],
#             "questions": [
#                 {
#                     "question_text": q['question_text'],
#                     "question_type": q['question_type'],
#                     "is_required": bool(q['is_required'])
#                 } for q in questions
#             ]
#         }

#         return render_template(
#             "Admin_Account/edit_form.html", form=existing_form
#         )

#     except Exception as e:
#         app.logger.error("Error in edit_form: %s", e, exc_info=True)
#         flash("An error occurred. Check server logs.", "error")
#         return redirect(url_for("dashboard_staff"))

# #----------------
# # FORM BUILDER STAFF
# #----------------
# # Staff: list all their forms
# @app.route('/form_builder_staff')
# def form_builder_staff():
#     # Ensure logged in and role is staff
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         staff_email = session.get('user')  # assuming session['user'] stores email

#         # --- Get staff ID ---
#         response_user = (
#             supabase
#             .table("users")
#             .select("id")
#             .eq("email", staff_email)
#             .single()
#             .execute()
#         )
#         staff_row = response_user.data

#         if not staff_row:
#             flash("User not found.", "error")
#             return redirect(url_for('login'))

#         staff_id = staff_row['id']

#         # --- Fetch forms with answered status ---
#         # Supabase does not support EXISTS in select directly,
#         # so we fetch forms and check answers separately.
#         response_forms = (
#             supabase
#             .table("forms")
#             .select("*, created_by (email)")
#             .eq("is_archived", False)
#             .order("title", ascending=True)
#             .execute()
#         )
#         forms = response_forms.data or []

#         # Add 'answered' field for each form
#         for form in forms:
#             answered_resp = (
#                 supabase
#                 .table("form_answers")
#                 .select("*")
#                 .eq("form_id", form['id'])
#                 .eq("user_id", staff_id)
#                 .limit(1)
#                 .execute()
#             )
#             form['answered'] = bool(answered_resp.data)

#         return render_template('Staff_Account/form_builder_staff.html', forms=forms)

#     except Exception as e:
#         app.logger.error("Error loading form_builder_staff: %s", e, exc_info=True)
#         flash("An error occurred while loading forms. Check server logs.", "error")
#         return render_template('Staff_Account/form_builder_staff.html', forms=[])

# #---------------------FORM LIST--------------------
# # Show public list of forms (all users can see)
# @app.route('/forms')
# def forms_list():
#     if 'user' not in session:
#         flash("Please log in.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Fetch forms with creator info
#         response = (
#             supabase
#             .table("forms")
#             .select("*, created_by (email)")
#             .order("title", ascending=True)
#             .execute()
#         )

#         forms = response.data or []

#         return render_template('forms_list.html', forms=forms)

#     except Exception as e:
#         app.logger.error("Error loading forms: %s", e, exc_info=True)
#         flash("An error occurred while loading forms. Check server logs.", "error")
#         return render_template('forms_list.html', forms=[])
    
# #-----------------------------CREATE FORM STAFF-------------------------------

# @app.route('/staff/forms/create', methods=['POST'])
# def create_form_staff():
#     # Ensure staff is logged in
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     title = request.form.get("title")
#     description = request.form.get("description")
#     fields_json = request.form.get("fields_json")  # JSON string from form builder

#     if not title:
#         flash("Form title is required.", "error")
#         return redirect(url_for('form_builder_staff'))

#     try:
#         # Get the creator user ID from Supabase
#         response = (
#             supabase
#             .table("users")
#             .select("id")
#             .eq("email", session['user'])
#             .execute()
#         )
#         creator_row = response.data[0] if response.data else None

#         if not creator_row:
#             flash("User not found.", "error")
#             return redirect(url_for('form_builder_staff'))

#         creator_id = creator_row['id']

#         # Insert new form
#         supabase.table("forms").insert({
#             "title": title,
#             "description": description,
#             "fields": fields_json,
#             "created_by": creator_id,
#             "created_at": datetime.now().isoformat()
#         }).execute()

#         flash("Form created successfully!", "success")
#         return redirect(url_for('form_builder_staff'))

#     except Exception as e:
#         app.logger.error("Error creating form: %s", e, exc_info=True)
#         flash("An error occurred while creating the form.", "error")
#         return redirect(url_for('form_builder_staff'))

# #---------------------------CREATE FORM--------------------------

# @app.route('/staff/forms/create', methods=['POST'])
# def create_form():
#     # Ensure staff is logged in
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Unauthorized access", "error")
#         return redirect(url_for('login'))

#     title = request.form.get("title")
#     description = request.form.get("description")
#     fields = request.form.get("fields_json")  # JSON string from form builder

#     try:
#         # Get the creator's user ID from Supabase
#         response = supabase.table("users").select("id").eq("email", session.get("user")).execute()
#         creator_row = response.data[0] if response.data else None

#         if not creator_row:
#             flash("User not found.", "error")
#             return redirect(url_for('form_builder_staff'))

#         creator_id = creator_row['id']

#         # Insert new form into Supabase
#         supabase.table("forms").insert({
#             "title": title,
#             "description": description,
#             "fields": fields,
#             "created_by": creator_id,
#             "created_at": datetime.now().isoformat()
#         }).execute()

#         flash("Form created successfully!", "success")
#         return redirect(url_for('form_builder_staff'))

#     except Exception as e:
#         app.logger.error("Error creating form: %s", e, exc_info=True)
#         flash("An error occurred while creating the form.", "error")
#         return redirect(url_for('form_builder_staff'))

# #---------------------SAVE FORM--------

# @app.route('/form_builder_staff/save', methods=['POST'])
# def save_form_staff():
#     data = request.get_json(force=True, silent=True)
#     if not data:
#         return {"success": False, "error": "No JSON body received"}, 400

#     if 'user_id' not in session:
#         return {"success": False, "error": "Not logged in"}, 403

#     form_id = data.get('id')  # Optional: if editing
#     title = data.get('title', '').strip()
#     description = data.get('description', '').strip()
#     questions = data.get('questions', [])

#     if not title:
#         return {"success": False, "error": "Title is required"}, 400

#     try:
#         if form_id:
#             # Update existing form
#             supabase.table("forms").update({
#                 "title": title,
#                 "description": description
#             }).eq("id", form_id).execute()

#             # Delete old questions
#             supabase.table("form_questions").delete().eq("form_id", form_id).execute()
#         else:
#             # Create new form
#             response = supabase.table("forms").insert({
#                 "title": title,
#                 "description": description,
#                 "created_by": session['user_id'],
#                 "created_at": datetime.now().isoformat()
#             }).execute()
#             form_id = response.data[0]['id']

#         # Insert questions
#         for q in questions:
#             q_text = q.get('question_text') or q.get('questionText') or ''
#             q_type = q.get('question_type') or q.get('type') or 'short'
#             is_required = bool(q.get('is_required') or q.get('required', False))

#             supabase.table("form_questions").insert({
#                 "form_id": form_id,
#                 "question_text": q_text,
#                 "question_type": q_type,
#                 "is_required": is_required
#             }).execute()

#         return {"success": True, "form_id": form_id}, 200

#     except Exception as e:
#         app.logger.error("Error saving form: %s", e, exc_info=True)
#         return {"success": False, "error": str(e)}, 500

# #------------------------SAVE EDIT FORM---------------------------------

# @app.route('/edit_form/<int:form_id>/save', methods=['POST'])
# def save_edit_form(form_id):
#     if "user_id" not in session:
#         return {"success": False, "error": "Not logged in"}, 401

#     data = request.get_json()

#     title = data.get("title", "").strip()
#     description = data.get("description", "").strip()
#     questions = data.get("questions", [])

#     try:
#         # --- Update form ---
#         supabase.table("forms").update({
#             "title": title,
#             "description": description
#         }).eq("id", form_id).execute()

#         # --- Delete old questions ---
#         supabase.table("questions").delete().eq("form_id", form_id).execute()

#         # --- Insert new questions ---
#         for q in questions:
#             supabase.table("questions").insert({
#                 "form_id": form_id,
#                 "question_text": q.get("question_text"),
#                 "question_type": q.get("question_type"),
#                 "is_required": bool(q.get("is_required", False))
#             }).execute()

#         return {"success": True}, 200

#     except Exception as e:
#         app.logger.error("Error saving form: %s", e, exc_info=True)
#         return {"success": False, "error": str(e)}, 500

# #-----------------Submit Form---------------

# @app.route('/submit_form', methods=['POST'])
# def submit_form():
#     data = request.form

#     last_name = data.get('lastName')
#     first_name = data.get('firstName')
#     middle_name = data.get('middleName')
#     ext_name = data.get('extName')
#     dob = data.get('dob')
#     age = data.get('age')
#     raw_sex = data.get('sex', '').strip()

#     valid_sex_values = {
#         'male': 'Male',
#         'female': 'Female',
#         'lgbtq+': 'LGBTQ+'
#     }
#     sex = valid_sex_values.get(raw_sex.lower(), None)

#     house_no = data.get('houseNo')
#     street_name = data.get('street')
#     barangay = data.get('barangay')
#     religion = data.get('religion')
#     other_religion = data.get('otherReligion')
#     contact_no = data.get('contact')
#     raw_date = data.get('dateOfInterview', '').strip()
#     date_of_interview = raw_date if raw_date != '' else None
#     job_type = data.get('jobType')
#     employer = data.get('employer')
#     employment_status = data.get('employmentStatus')
#     work_place = data.get('workPlace')
#     work_other_text = data.get('workOtherText')
#     monthly_income = data.get("monthly_income")

#     monthly_income = float(monthly_income) if monthly_income else None
#     respondent_id = str(uuid.uuid4())

#     try:
#         # --- Insert respondent ---
#         supabase.table("respondents").insert({
#             "respondent_id": respondent_id,
#             "resident_id": respondent_id,
#             "last_name": last_name,
#             "first_name": first_name,
#             "middle_name": middle_name,
#             "ext_name": ext_name,
#             "dob": dob,
#             "age": age,
#             "sex": sex,
#             "house_no": house_no,
#             "street_name": street_name,
#             "barangay": barangay,
#             "religion": religion,
#             "other_religion": other_religion,
#             "contact_no": contact_no,
#             "date_of_interview": date_of_interview,
#             "job_type": job_type,
#             "employer": employer,
#             "employment_status": employment_status,
#             "work_place_other_text": work_other_text,
#             "monthly_income": monthly_income
#         }).execute()

#         user = session.get('user')
#         if user:
#             # --- Log team activity ---
#             supabase.table("team_activities").insert({
#                 "user_id": user['id'],
#                 "action": f"Submitted a respondent form for {first_name} {last_name}",
#                 "item_type": "form",
#                 "item_name": f"{first_name} {last_name}"
#             }).execute()

#             # --- Insert submitted form record ---
#             supabase.table("submitted_forms").insert({
#                 "user_id": user['id'],
#                 "respondent_id": respondent_id,
#                 "status": "completed"
#             }).execute()

#         flash("Form submitted successfully!", "success")
#         return redirect(url_for('view_respondents'))

#     except Exception as e:
#         app.logger.error("Error submitting form: %s", e, exc_info=True)
#         flash("Failed to submit form. Check server logs.", "error")
#         return redirect(url_for('view_respondents'))

# #------------------VIEW RESPONDENTS----------------------

# @app.route('/view_respondents')
# def view_respondents():
#     if 'user_id' not in session:
#         flash("Please log in first", "error")
#         return redirect(url_for('login'))

#     try:
#         # --- Fetch respondents ---
#         response = (
#             supabase
#             .table("respondents")
#             .select("*")
#             .order("created_at", desc=True)
#             .execute()
#         )
#         respondents = response.data  # list of dicts

#         # --- Fetch current user ---
#         user_resp = (
#             supabase
#             .table("users")
#             .select("*")
#             .eq("id", session['user_id'])
#             .single()
#             .execute()
#         )
#         user = user_resp.data

#         return render_template(
#             'Forms/view_respondents.html',
#             respondents=respondents,
#             user=user
#         )

#     except Exception as e:
#         app.logger.error("Error fetching respondents: %s", e, exc_info=True)
#         flash("Failed to load respondents. Check server logs.", "error")
#         return render_template(
#             'Forms/view_respondents.html',
#             respondents=[],
#             user=None
#         )
# #---------------------------VIEW RESPONDENTS ADMIN---------------

# @app.route('/view_respondents_admin')
# def view_respondents_admin():
#     if 'user_id' not in session:
#         flash("Please log in first", "error")
#         return redirect(url_for('login'))

#     try:
#         # --- Fetch all respondents ---
#         response = (
#             supabase
#             .table("respondents")
#             .select("*")
#             .order("created_at", desc=True)
#             .execute()
#         )
#         respondents = response.data  # list of dicts

#         # --- Fetch current admin user ---
#         user_resp = (
#             supabase
#             .table("users")
#             .select("*")
#             .eq("id", session['user_id'])
#             .single()
#             .execute()
#         )
#         user = user_resp.data

#         return render_template(
#             'Forms/view_respondents_admin.html',
#             respondents=respondents,
#             user=user
#         )

#     except Exception as e:
#         app.logger.error("Error fetching respondents: %s", e, exc_info=True)
#         flash("Failed to load respondents. Check server logs.", "error")
#         return render_template(
#             'Forms/view_respondents_admin.html',
#             respondents=[],
#             user=None
#         )

# #-------------------------SUBMITTED FORMS STAFF----------------------------

# @app.route('/staff/form/<int:form_id>/submissions', methods=['GET'])
# def submitted_forms_staff(form_id):
#     # Ensure staff is logged in
#     if 'user_id' not in session or session.get('role') != 'staff':
#         flash("Access denied", "error")
#         return redirect(url_for('login'))

#     try:
#         # --- Fetch the form info ---
#         form_resp = (
#             supabase
#             .table("forms")
#             .select("*")
#             .eq("id", form_id)
#             .single()
#             .execute()
#         )
#         form = form_resp.data
#         if not form:
#             flash("Form not found.", "error")
#             return redirect(url_for('form_builder_staff'))

#         # --- Fetch submissions for this form ---
#         submissions_resp = (
#             supabase
#             .table("submissions")
#             .select("*")
#             .eq("form_id", form_id)
#             .execute()
#         )
#         submissions = submissions_resp.data  # list of dicts

#         return render_template(
#             'Staff_Account/submitted_forms_staff.html',
#             form=form,
#             submissions=submissions
#         )

#     except Exception as e:
#         app.logger.error("Error fetching submissions: %s", e, exc_info=True)
#         flash("Failed to load submissions. Check server logs.", "error")
#         return render_template(
#             'Staff_Account/submitted_forms_staff.html',
#             form=None,
#             submissions=[]
#         )

# #----------------
# #     FORMS
# #-----------------

# # -----------------------staff forms------------------

# @app.route('/staff/forms')
# def staff_forms():
#     # Ensure staff is logged in
#     if 'user_id' not in session or session.get('role') != 'staff':
#         flash("Access denied", "error")
#         return redirect(url_for('login'))

#     try:
#         # Fetch all created forms, ordered by createdAt descending
#         response = (
#             supabase
#             .table("created_forms")
#             .select("*")
#             .order("createdAt", desc=True)
#             .execute()
#         )

#         forms = response.data  # list of dicts

#         return render_template('staff_forms_list.html', forms=forms)

#     except Exception as e:
#         app.logger.error("Error fetching staff forms: %s", e, exc_info=True)
#         flash("Failed to load forms. Check server logs.", "error")
#         return render_template('staff_forms_list.html', forms=[])

# #------------------------------------STAFF FORM---------------------------

# @app.route('/staff/form', methods=['GET', 'POST'])
# def staff_form():
#     # Ensure staff is logged in
#     if 'user_id' not in session or session.get('role') != 'staff':
#         flash("Unauthorized access")
#         return redirect(url_for('login'))

#     user_id = session['user_id']

#     if request.method == 'POST':
#         # ---- Collect general info ----
#         general = {
#             "lastName": request.form.get("lastName"),
#             "firstName": request.form.get("firstName"),
#             "middleName": request.form.get("middleName"),
#             "extName": request.form.get("extName"),
#             "dob": request.form.get("dob"),
#             "age": request.form.get("age"),
#             "sex": request.form.get("sex"),
#             "houseNo": request.form.get("houseNo"),
#             "street": request.form.get("street"),
#             "barangay": request.form.get("barangay"),
#             "religion": request.form.get("religion"),
#             "otherReligion": request.form.get("otherReligion"),
#             "contact": request.form.get("contact"),
#             "dateOfInterview": request.form.get("dateOfInterview"),
#         }

#         # ---- Employment info ----
#         employment = {
#             "jobType": request.form.get("jobType"),
#             "employmentStatus": request.form.get("employmentStatus"),
#             "workPlace": request.form.get("workPlace"),
#             "employer": request.form.get("employer"),
#             "workOtherText": request.form.get("workOtherText"),
#             "monthlyIncome": request.form.get("monthlyIncome"),
#             "underemployedReason": request.form.get("underemployedReason"),
#             "unemployedReason": request.form.get("unemployedReason"),
#             "otherUnemployedText": request.form.get("otherUnemployedText"),
#             "ofwStatus": request.form.get("ofwStatus"),
#             "ofwCountry": request.form.get("ofwCountry"),
#             "ofwOccupation": request.form.get("ofwOccupation"),
#             "ofwContractPeriod": request.form.get("ofwContractPeriod"),
#             "returnAbroad": request.form.get("returnAbroad"),
#             "pesoInterest": request.form.get("pesoInterest"),
#         }

#         # ---- Youth info ----
#         youth = None
#         age = request.form.get("age")
#         if age and 15 <= int(age) <= 30:
#             youth = {
#                 "highestEducation": request.form.get("highestEducation"),
#                 "stillInSchool": request.form.get("stillInSchool"),
#                 "reasonLeavingSchool": request.form.get("reasonLeavingSchool"),
#                 "otherReason": request.form.get("otherReason"),
#                 "alsInterest": request.form.get("alsInterest") == "on",
#                 "voterStatus": request.form.get("voterStatus"),
#                 "status": request.form.get("youthStatus"),
#                 "youthMemberOrg": request.form.get("youthMemberOrg") == "on",
#                 "orgName": request.form.get("orgName"),
#                 "orgInterest": request.form.get("orgInterest"),
#                 "skSuggestion": request.form.get("skSuggestion"),
#             }

#         # ---- Children info ----
#         children = None
#         if age and 0 <= int(age) <= 4:
#             children = {
#                 "hasBirthCert": request.form.get("hasBirthCert") == "on",
#                 "immunizationStatus": request.form.get("immunizationStatus"),
#                 "attendsSchool": request.form.get("attendsSchool") == "on",
#                 "schoolName": request.form.get("schoolName"),
#                 "gradeLevel": request.form.get("gradeLevel"),
#                 "healthProblems": request.form.get("healthProblems"),
#             }

#         # ---- Save to Supabase ----
#         try:
#             response = supabase.table("respondents").insert([{
#                 "user_id": user_id,
#                 "general_info": general,
#                 "employment_info": employment,
#                 "youth_info": youth,
#                 "children_info": children
#             }]).execute()

#             if response.error:
#                 flash(f"Failed to submit form: {response.error.message}", "error")
#                 return redirect(url_for("staff_form"))

#             flash("Form submitted successfully!", "success")
#             return redirect(url_for("staff_dashboard"))

#         except Exception as e:
#             app.logger.error("Error submitting staff form: %s", e, exc_info=True)
#             flash("An error occurred while submitting the form.", "error")
#             return redirect(url_for("staff_form"))

#     # ---- GET: fetch logged-in user for sidebar ----
#     user_resp = supabase.table("users").select("*").eq("id", user_id).single().execute()
#     user = user_resp.data if not user_resp.error else None

#     return render_template("Forms/staff_form.html", user=user)

# #---------------------------ADMIN FORMS------------------------------

# @app.route('/admin_forms', methods=['GET', 'POST'])
# def admin_forms():
#     # Ensure admin is logged in
#     if 'user_id' not in session or session.get('role') != 'admin':
#         flash("Unauthorized access")
#         return redirect(url_for('login'))

#     user_id = session['user_id']

#     if request.method == 'POST':
#         # ---- Collect general info ----
#         general = {
#             "lastName": request.form.get("lastName"),
#             "firstName": request.form.get("firstName"),
#             "middleName": request.form.get("middleName"),
#             "extName": request.form.get("extName"),
#             "dob": request.form.get("dob"),
#             "age": request.form.get("age"),
#             "sex": request.form.get("sex"),
#             "houseNo": request.form.get("houseNo"),
#             "street": request.form.get("street"),
#             "barangay": request.form.get("barangay"),
#             "religion": request.form.get("religion"),
#             "otherReligion": request.form.get("otherReligion"),
#             "contact": request.form.get("contact"),
#             "dateOfInterview": request.form.get("dateOfInterview"),
#         }

#         # ---- Employment info ----
#         employment = {
#             "jobType": request.form.get("jobType"),
#             "employmentStatus": request.form.get("employmentStatus"),
#             "workPlace": request.form.get("workPlace"),
#             "employer": request.form.get("employer"),
#             "workOtherText": request.form.get("workOtherText"),
#             "monthlyIncome": request.form.get("monthlyIncome"),
#             "underemployedReason": request.form.get("underemployedReason"),
#             "unemployedReason": request.form.get("unemployedReason"),
#             "otherUnemployedText": request.form.get("otherUnemployedText"),
#             "ofwStatus": request.form.get("ofwStatus"),
#             "ofwCountry": request.form.get("ofwCountry"),
#             "ofwOccupation": request.form.get("ofwOccupation"),
#             "ofwContractPeriod": request.form.get("ofwContractPeriod"),
#             "returnAbroad": request.form.get("returnAbroad"),
#             "pesoInterest": request.form.get("pesoInterest"),
#         }

#         # ---- Youth info (if shown) ----
#         youth = None
#         age = request.form.get("age")
#         if age and 15 <= int(age) <= 30:
#             youth = {
#                 "highestEducation": request.form.get("highestEducation"),
#                 "stillInSchool": request.form.get("stillInSchool"),
#                 "reasonLeavingSchool": request.form.get("reasonLeavingSchool"),
#                 "otherReason": request.form.get("otherReason"),
#                 "alsInterest": request.form.get("alsInterest") == "on",
#                 "voterStatus": request.form.get("voterStatus"),
#                 "status": request.form.get("youthStatus"),
#                 "youthMemberOrg": request.form.get("youthMemberOrg") == "on",
#                 "orgName": request.form.get("orgName"),
#                 "orgInterest": request.form.get("orgInterest"),
#                 "skSuggestion": request.form.get("skSuggestion"),
#             }

#         # ---- Children info (if shown) ----
#         children = None
#         if age and 0 <= int(age) <= 4:
#             children = {
#                 "hasBirthCert": request.form.get("hasBirthCert") == "on",
#                 "immunizationStatus": request.form.get("immunizationStatus"),
#                 "attendsSchool": request.form.get("attendsSchool") == "on",
#                 "schoolName": request.form.get("schoolName"),
#                 "gradeLevel": request.form.get("gradeLevel"),
#                 "healthProblems": request.form.get("healthProblems"),
#             }

#         # ---- Save to Supabase ----
#         try:
#             response = supabase.table("respondents").insert([{
#                 "user_id": user_id,
#                 "general_info": general,
#                 "employment_info": employment,
#                 "youth_info": youth,
#                 "children_info": children
#             }]).execute()

#             if response.error:
#                 flash(f"Failed to submit form: {response.error.message}", "error")
#                 return redirect(url_for("admin_forms"))

#             flash("Form submitted successfully!", "success")
#             return redirect(url_for("dashboard_admin"))

#         except Exception as e:
#             app.logger.error("Error submitting admin form: %s", e, exc_info=True)
#             flash("An error occurred while submitting the form.", "error")
#             return redirect(url_for("admin_forms"))

#     # ---- GET: fetch logged-in admin user for sidebar ----
#     user_resp = supabase.table("users").select("*").eq("id", user_id).single().execute()
#     user = user_resp.data if not user_resp.error else None

#     return render_template("Forms/admin_forms.html", user=user)


# #-----------------General Info Card Form -----------------

# @app.route("/general_info", methods=["GET", "POST"])
# def general_info():
#     if request.method == "POST":
#         # Ensure user is logged in
#         if 'user_id' not in session:
#             flash("Please log in first.", "error")
#             return redirect(url_for("login"))

#         user_id = session['user_id']

#         # Collect general info
#         general = {
#             "lastName": request.form.get("lastName"),
#             "firstName": request.form.get("firstName"),
#             "middleName": request.form.get("middleName"),
#             "extName": request.form.get("extName"),
#             "dob": request.form.get("dob"),
#             "age": request.form.get("age"),
#             "sex": request.form.get("sex"),
#             "houseNo": request.form.get("houseNo"),
#             "street": request.form.get("streetName"),
#             "barangay": request.form.get("barangay"),
#             "religion": request.form.get("religion"),
#             "otherReligion": request.form.get("otherReligion"),
#             "contactNo": request.form.get("contactNo"),
#             "dateOfInterview": request.form.get("dateOfInterview"),
#         }

#         try:
#             # Insert general info into Supabase
#             response = supabase.table("respondents").insert([{
#                 "user_id": user_id,
#                 "general_info": general
#             }]).execute()

#             if response.error:
#                 flash(f"Failed to submit general info: {response.error.message}", "error")
#             else:
#                 flash("General info submitted successfully!", "success")

#         except Exception as e:
#             app.logger.error("Error saving general info: %s", e, exc_info=True)
#             flash("An error occurred while saving your info.", "error")

#         return redirect(url_for("general_info"))

#     # Predefined options
#     barangays = [
#         "De La Paz","Barangay Zone I (Poblacion)","Barangay Zone II (Poblacion)",
#         "Barangay Zone III (Poblacion)","Barangay Zone IV (Poblacion)",
#         "Barangay Zone V (Poblacion)","Barangay Zone VI (Poblacion)",
#         "Barangay Zone VII (Poblacion)","Barangay Zone VIII (Poblacion)",
#         "San Antonio","San Buenaventura","San Diego","San Isidro",
#         "San Jose","San Juan","San Luis","San Pablo","San Pedro",
#         "San Rafael","San Roque","San Salvador","Santo Domingo","Santo Tomas"
#     ]

#     religions = [
#         "Roman Catholic","Aglipayan","Iglesia ni Cristo","Islam (Muslim)",
#         "Christian (Evangelical / Born Again / Baptist / Pentecostal / Methodist)",
#         "Jehovah’s Witness","Seventh-day Adventist","Others"
#     ]

#     sexes = ["Male", "Female", "LGBTQ+"]

#     return render_template("general_info.html", barangays=barangays, religions=religions, sexes=sexes)

# #-----------------Children Info Form -----------------

# @app.route("/children_info_auto", methods=["GET", "POST"])
# def children_info_auto():
#     if request.method == "POST":
#         # Ensure user is logged in
#         if 'user_id' not in session:
#             flash("Please log in first.", "error")
#             return redirect(url_for("login"))

#         user_id = session['user_id']

#         # Collect children info from form
#         children_info = {
#             "hasBirthCert": request.form.get("hasBirthCert") == "on",
#             "immunizationStatus": request.form.get("immunizationStatus"),
#             "attendsSchool": request.form.get("attendsSchool") == "on",
#             "schoolName": request.form.get("schoolName"),
#             "gradeLevel": request.form.get("gradeLevel"),
#             "healthProblems": request.form.get("healthProblems"),
#         }

#         try:
#             # Insert into Supabase 'children_info' table
#             response = supabase.table("children_info").insert([{
#                 "user_id": user_id,
#                 "children_info": children_info
#             }]).execute()

#             if response.error:
#                 flash(f"Failed to save children info: {response.error.message}", "error")
#             else:
#                 flash("Child information saved successfully!", "success")

#         except Exception as e:
#             app.logger.error("Error saving children info: %s", e, exc_info=True)
#             flash("An error occurred while saving the info.", "error")

#         return redirect(url_for("children_info_auto"))

#     return render_template("children_info_auto.html")

# #-----------------Employment Info Card Form -----------------

# @app.route('/employment', methods=['GET', 'POST'])
# def employment():
#     if 'user_id' not in session:
#         flash("Please log in first.", "error")
#         return redirect(url_for("login"))

#     if request.method == 'POST':
#         user_id = session['user_id']

#         # Collect form data
#         employment_info = {
#             "jobType": request.form.get("jobType"),
#             "employmentStatus": request.form.get("employmentStatus"),
#             "workPlace": request.form.get("workPlace"),
#             "employer": request.form.get("employer"),
#             "workOtherText": request.form.get("workOtherText"),
#             "monthlyIncome": request.form.get("monthlyIncome"),
#             "underemployedReason": request.form.get("underemployedReason"),
#             "unemployedReason": request.form.get("unemployedReason"),
#             "otherUnemployedText": request.form.get("otherUnemployedText"),
#             "ofwStatus": request.form.get("ofwStatus"),
#             "ofwCountry": request.form.get("ofwCountry"),
#             "ofwOccupation": request.form.get("ofwOccupation"),
#             "ofwContractPeriod": request.form.get("ofwContractPeriod"),
#             "returnAbroad": request.form.get("returnAbroad"),
#             "pesoInterest": request.form.get("pesoInterest"),
#         }

#         try:
#             # Insert into Supabase table 'employment_info'
#             response = supabase.table("employment_info").insert([{
#                 "user_id": user_id,
#                 "employment_info": employment_info
#             }]).execute()

#             if response.error:
#                 flash(f"Failed to save employment info: {response.error.message}", "error")
#             else:
#                 flash("Employment information saved successfully!", "success")
            
#         except Exception as e:
#             app.logger.error("Error saving employment info: %s", e, exc_info=True)
#             flash("An error occurred while saving the info.", "error")

#         return redirect(url_for('employment'))

#     return render_template('employment_form.html')

# #------------
# # VIEW FORMS
# #------------

# @app.route('/form/<int:form_id>')
# def view_form(form_id):
#     try:
#         # Fetch the form
#         form_resp = supabase.table("forms").select("*").eq("id", form_id).single().execute()
#         if form_resp.error:
#             flash(f"Failed to load form: {form_resp.error.message}", "error")
#             return redirect(url_for("dashboard_staff"))
#         form = form_resp.data

#         # Fetch questions for this form, ordered by position
#         questions_resp = supabase.table("questions").select("*").eq("form_id", form_id).order("position", ascending=True).execute()
#         if questions_resp.error:
#             flash(f"Failed to load questions: {questions_resp.error.message}", "error")
#             questions = []
#         else:
#             questions = questions_resp.data

#         # Fetch options for each question
#         for q in questions:
#             options_resp = supabase.table("question_options").select("option_text").eq("question_id", q["id"]).execute()
#             q["options"] = options_resp.data if not options_resp.error else []

#         return render_template("Forms/view_form.html", form=form, questions=questions)

#     except Exception as e:
#         app.logger.error("Error fetching form: %s", e, exc_info=True)
#         flash("An error occurred while loading the form.", "error")
#         return redirect(url_for("dashboard_staff"))

# #----------------
# # Delete Form 
# #---------------

# @app.route('/admin_trash')
# def admin_trash():
#     # --- Check admin access ---
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Fetch all items from trash, ordered by deleted_date descending
#         trash_resp = supabase.table("trash").select("*").order("deleted_date", ascending=False).execute()
#         if trash_resp.error:
#             flash(f"Failed to load trash items: {trash_resp.error.message}", "error")
#             items = []
#         else:
#             items = trash_resp.data

#         return render_template('Admin_Account/admin_trash.html', items=items)

#     except Exception as e:
#         app.logger.error("Error fetching trash items: %s", e, exc_info=True)
#         flash("An error occurred while loading trash items.", "error")
#         return render_template('Admin_Account/admin_trash.html', items=[])

# #------------------------------RESTORE USER-----------------------------

# @app.route('/restore_user/<int:item_id>', methods=['POST'])
# def restore_user(item_id):
#     # --- Check admin access ---
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # --- Fetch the trashed user ---
#         trash_resp = supabase.table("trash").select("*").eq("id", item_id).eq("type", "user").execute()
#         if trash_resp.error:
#             flash(f"Error fetching trash item: {trash_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         items = trash_resp.data
#         if not items:
#             flash("User not found in trash.", "error")
#             return redirect(url_for('view_trash'))

#         user_id = items[0]["item_id"]

#         # --- Restore user: set status to approved ---
#         update_resp = supabase.table("users").update({"status": "approved"}).eq("id", user_id).execute()
#         if update_resp.error:
#             flash(f"Failed to restore user: {update_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         # --- Delete from trash ---
#         delete_resp = supabase.table("trash").delete().eq("id", item_id).execute()
#         if delete_resp.error:
#             flash(f"Failed to remove item from trash: {delete_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         flash("User restored successfully!", "success")
#         return redirect(url_for('user_list'))

#     except Exception as e:
#         app.logger.error("Error restoring user: %s", e, exc_info=True)
#         flash("An unexpected error occurred while restoring the user.", "error")
#         return redirect(url_for('view_trash'))

# #---------------------------RESTORE TEAM-----------------

# @app.route('/restore_team/<int:trash_id>', methods=['POST'])
# def restore_team(trash_id):
#     # --- Check admin access ---
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # --- Fetch the deleted team from trash ---
#         trash_resp = supabase.table("trash").select("*").eq("id", trash_id).eq("type", "team").execute()
#         if trash_resp.error:
#             flash(f"Error fetching trash item: {trash_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         items = trash_resp.data
#         if not items:
#             flash("Team not found in trash.", "error")
#             return redirect(url_for('view_trash'))

#         deleted_team = items[0]

#         # --- Restore the team ---
#         # Use a safe team_id or truncate
#         team_id_safe = deleted_team['name'][:10]  # optional: generate unique ID if needed

#         insert_team_resp = supabase.table("teams").insert({
#             "id": deleted_team['item_id'],
#             "team_name": deleted_team['name'],
#             "team_id": team_id_safe
#         }).execute()

#         if insert_team_resp.error:
#             flash(f"Failed to restore team: {insert_team_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         # --- Restore team members ---
#         try:
#             members = json.loads(deleted_team['description'])
#             for m in members:
#                 supabase.table("team_members").insert({
#                     "team_id": deleted_team['item_id'],
#                     "user_id": m['id']
#                 }).execute()
#         except json.JSONDecodeError:
#             pass  # No members to restore or invalid JSON

#         # --- Remove from trash ---
#         delete_resp = supabase.table("trash").delete().eq("id", trash_id).execute()
#         if delete_resp.error:
#             flash(f"Failed to remove item from trash: {delete_resp.error.message}", "error")
#             return redirect(url_for('view_trash'))

#         flash("Team restored successfully!", "success")
#         return redirect(url_for('teams'))

#     except Exception as e:
#         app.logger.error("Error restoring team: %s", e, exc_info=True)
#         flash("An unexpected error occurred while restoring the team.", "error")
#         return redirect(url_for('view_trash'))

# #--------------------------PERMANENT DELETE--------------

# @app.route('/permanent_delete/<int:item_id>', methods=['POST'])
# def permanent_delete(item_id):
#     # Optional: check if user is admin
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         delete_resp = supabase.table("trash").delete().eq("id", item_id).execute()

#         if delete_resp.error:
#             flash(f"Failed to permanently delete item: {delete_resp.error.message}", "error")
#             return redirect(url_for('admin_trash'))

#         flash("Item permanently deleted!", "success")
#         return redirect(url_for('admin_trash'))

#     except Exception as e:
#         app.logger.error("Error permanently deleting item: %s", e, exc_info=True)
#         flash("An unexpected error occurred while deleting the item.", "error")
#         return redirect(url_for('admin_trash'))

# #----------------------TRASH BIN----------------------

# @app.route('/staff/trash_bin')
# def trash_bin_staff():
#     # Ensure logged-in staff
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     user_id = session.get('user_id')

#     try:
#         # Fetch forms deleted by this staff
#         response = (
#             supabase
#             .table("trash")
#             .select("id, item_id, name, description, deleted_date")
#             .eq("type", "form")
#             .eq("deleted_by", user_id)
#             .order("deleted_date", desc=True)
#             .execute()
#         )

#         if response.error:
#             flash(f"Error fetching trash: {response.error.message}", "error")
#             items = []
#         else:
#             items = response.data

#     except Exception as e:
#         app.logger.error("Error fetching staff trash: %s", e, exc_info=True)
#         flash("An unexpected error occurred.", "error")
#         items = []

#     return render_template("Staff_Account/trash_bin_staff.html", items=items)

# #---------------DELETE---------------------------

# @app.route('/delete_user/<int:user_id>', methods=['POST'])
# def delete_user(user_id):
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     deleted_by = session.get('email')

#     try:
#         # 1. Fetch the user
#         response = supabase.table("users").select("*").eq("id", user_id).single().execute()
#         if response.error or not response.data:
#             flash("User not found.", "error")
#             return redirect(url_for('user_list'))

#         user = response.data

#         # 2. Insert into trash
#         trash_response = supabase.table("trash").insert({
#             "item_id": user["id"],
#             "type": "user",
#             "name": f"{user['first_name']} {user['last_name']}",
#             "description": user["email"],
#             "deleted_by": deleted_by
#         }).execute()

#         if trash_response.error:
#             flash(f"Failed to move user to trash: {trash_response.error.message}", "error")
#             return redirect(url_for('user_list'))

#         # 3. Soft-delete user
#         update_response = supabase.table("users").update({"status": "deleted"}).eq("id", user_id).execute()
#         if update_response.error:
#             flash(f"Failed to update user status: {update_response.error.message}", "error")
#             return redirect(url_for('user_list'))

#         flash("User moved to Trash Bin!", "success")
#         return redirect(url_for('user_list'))

#     except Exception as e:
#         app.logger.error("Error deleting user: %s", e, exc_info=True)
#         flash("An unexpected error occurred.", "error")
#         return redirect(url_for('user_list'))

# #--------------------EMPTY TRASH------------------------

# # Make sure you already initialized your Supabase client
# # supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# @app.route('/empty_trash', methods=['POST'])
# def empty_trash():
#     if 'user' not in session or session.get('role') != 'admin':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Permanently delete all items in trash
#         response = supabase.table("trash").delete().execute()
#         if response.error:
#             flash(f"Error emptying trash: {response.error.message}", "error")
#         else:
#             flash("Trash bin emptied successfully.", "success")

#     except Exception as e:
#         app.logger.error("Error emptying trash: %s", e, exc_info=True)
#         flash(f"Unexpected error: {str(e)}", "error")

#     return redirect(url_for('admin_trash'))


# def cleanup_trash():
#     """Delete trash items older than 30 days."""
#     try:
#         # Supabase SQL filter: deleted_date < now() - interval '30 days'
#         response = supabase.table("trash").delete().lt("deleted_date", "now() - interval '30 days'").execute()
#         if response.error:
#             app.logger.error("Error cleaning up trash: %s", response.error.message)
#     except Exception as e:
#         app.logger.error("Unexpected error cleaning up trash: %s", e, exc_info=True)

# #---------------------VIEW TRASH-------------------------------

# @app.route('/trash')
# def view_trash():
#     # Optional: clean up old trash entries first
#     cleanup_trash()

#     try:
#         # Fetch all trash items, ordered by deleted_date descending
#         response = supabase.table("trash").select(
#             "id, type, name, description, deleted_by, deleted_date"
#         ).order("deleted_date", desc=True).execute()

#         if response.error:
#             flash(f"Error fetching trash: {response.error.message}", "error")
#             items = []
#         else:
#             # Supabase returns a list under response.data
#             items = response.data

#     except Exception as e:
#         app.logger.error("Error fetching trash: %s", e, exc_info=True)
#         flash("Unexpected error fetching trash.", "error")
#         items = []

#     return render_template("Admin_Account/admin_trash.html", items=items)

# #----------------------------DELETE FORM ACTION--------------------------------

# @app.route('/delete_form/<int:form_id>', methods=['POST'])
# def delete_form_action(form_id):
#     try:
#         # 1. Fetch the form
#         response = supabase.table("forms").select("*").eq("id", form_id).single().execute()
#         if response.error or not response.data:
#             flash("Form not found.", "error")
#             return redirect(url_for('form_builder'))

#         form = response.data

#         # 2. Insert into trash
#         trash_insert = supabase.table("trash").insert({
#             "item_type": "form",
#             "item_name": form.get("title") or form.get("name") or f"Form {form_id}",
#             "deleted_by": session.get("user_name", "Admin"),
#             "deleted_date": "now()",  # Supabase accepts server-side timestamps as "now()"
#             "description": form.get("description") or "No description"
#         }).execute()

#         if trash_insert.error:
#             flash(f"Error moving form to trash: {trash_insert.error.message}", "error")
#             return redirect(url_for('form_builder'))

#         # 3. Delete the form
#         delete_response = supabase.table("forms").delete().eq("id", form_id).execute()
#         if delete_response.error:
#             flash(f"Error deleting form: {delete_response.error.message}", "error")
#             return redirect(url_for('form_builder'))

#         flash("Form moved to Trash.", "success")
#         return redirect(url_for('form_builder'))

#     except Exception as e:
#         app.logger.error("Error deleting form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while deleting the form.", "error")
#         return redirect(url_for('form_builder'))

# #-------------------------DELETE FORM STAFF----------------------

# @app.route('/staff/forms/delete/<int:form_id>', methods=['POST'])
# def delete_form_staff(form_id):
#     # Ensure user is staff
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     user_id = session.get('user_id')

#     try:
#         # 1. Fetch the form
#         form_response = supabase.table("forms").select("title, description").eq("id", form_id).single().execute()
#         if form_response.error or not form_response.data:
#             flash("Form not found or access denied.", "error")
#             return redirect(url_for('form_builder_staff'))

#         form = form_response.data

#         # 2. Insert into trash
#         trash_response = supabase.table("trash").insert({
#             "item_id": form_id,
#             "type": "form",
#             "name": form.get("title"),
#             "description": form.get("description") or "",
#             "deleted_by": user_id,
#             "deleted_date": datetime.utcnow().isoformat()  # store UTC timestamp
#         }).execute()

#         if trash_response.error:
#             flash(f"Error moving form to trash: {trash_response.error.message}", "error")
#             return redirect(url_for('form_builder_staff'))

#         # 3. Mark form as archived
#         archive_response = supabase.table("forms").update({"status": "archived"}).eq("id", form_id).execute()
#         if archive_response.error:
#             flash(f"Error archiving form: {archive_response.error.message}", "error")
#             return redirect(url_for('form_builder_staff'))

#         flash("Form moved to trash.", "success")
#         return redirect(url_for('trash_bin_staff'))

#     except Exception as e:
#         app.logger.error("Error deleting form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while deleting the form.", "error")
#         return redirect(url_for('form_builder_staff'))

# #-------------------------PERMANENT DELETE FORM STAFF----------------------

# @app.route('/staff/trash_bin/delete/<int:item_id>', methods=['POST'])
# def permanent_delete_form_staff(item_id):
#     # Ensure user is staff
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # 1. Fetch form_id from trash
#         trash_response = supabase.table("trash").select("item_id").eq("id", item_id).eq("type", "form").single().execute()
#         if trash_response.error or not trash_response.data:
#             flash("Form not found in trash.", "error")
#             return redirect(url_for('trash_bin_staff'))

#         form_id = trash_response.data.get("item_id")

#         # 2. Delete the form from forms table
#         form_delete = supabase.table("forms").delete().eq("id", form_id).execute()
#         if form_delete.error:
#             flash(f"Error deleting form: {form_delete.error.message}", "error")
#             return redirect(url_for('trash_bin_staff'))

#         # 3. Remove item from trash
#         trash_delete = supabase.table("trash").delete().eq("id", item_id).execute()
#         if trash_delete.error:
#             flash(f"Error removing from trash: {trash_delete.error.message}", "error")
#             return redirect(url_for('trash_bin_staff'))

#         flash("Form permanently deleted!", "success")
#         return redirect(url_for('trash_bin_staff'))

#     except Exception as e:
#         app.logger.error("Error permanently deleting form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while deleting the form.", "error")
#         return redirect(url_for('trash_bin_staff'))

# #----------------
# # Archieve Form 
# #----------------

# @app.route('/forms/<int:form_id>/archive', methods=['POST'])
# def archive_form(form_id):
#     # Check if user is staff or admin
#     if 'user' not in session or session.get('role') not in ('staff', 'admin'):
#         flash("Unauthorized.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Update the form to set is_archived = True
#         response = supabase.table("forms").update({"is_archived": True}).eq("id", form_id).execute()

#         if response.error:
#             flash(f"Error archiving form: {response.error.message}", "error")
#             return redirect(url_for('form_builder_staff'))

#         flash("Form archived successfully.", "info")
#         return redirect(url_for('form_builder_staff'))

#     except Exception as e:
#         app.logger.error("Error archiving form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while archiving the form.", "error")
#         return redirect(url_for('form_builder_staff'))

# #----------------
# # Restore Form 
# #----------------

# @app.route('/forms/<int:form_id>/restore', methods=['POST'])
# def restore_form(form_id):
#     # Check if user is staff or admin
#     if 'user' not in session or session.get('role') not in ('staff', 'admin'):
#         flash("Unauthorized.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Update the form to set is_archived = False
#         response = supabase.table("forms").update({"is_archived": False}).eq("id", form_id).execute()

#         if response.error:
#             flash(f"Error restoring form: {response.error.message}", "error")
#             return redirect(url_for('archived_forms'))

#         flash("Form restored.", "success")
#         return redirect(url_for('archived_forms'))

#     except Exception as e:
#         app.logger.error("Error restoring form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while restoring the form.", "error")
#         return redirect(url_for('archived_forms'))

# #--------------------------RESTORE FORM--------------------

# @app.route('/staff/trash_bin/restore/<int:item_id>', methods=['POST'])
# def restore_form_staff(item_id):
#     # Ensure user is staff
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     try:
#         # Fetch deleted form from trash
#         trash_resp = supabase.table("trash").select("*").eq("id", item_id).eq("type", "form").execute()

#         if trash_resp.error or not trash_resp.data:
#             flash("Form not found in trash.", "error")
#             return redirect(url_for('trash_bin_staff'))

#         deleted_form = trash_resp.data[0]
#         form_id = deleted_form['item_id']

#         # Restore the form status
#         update_resp = supabase.table("forms").update({"status": "active"}).eq("id", form_id).execute()
#         if update_resp.error:
#             flash(f"Error restoring form: {update_resp.error.message}", "error")
#             return redirect(url_for('trash_bin_staff'))

#         # Remove from trash
#         del_resp = supabase.table("trash").delete().eq("id", item_id).execute()
#         if del_resp.error:
#             flash(f"Error removing form from trash: {del_resp.error.message}", "error")
#             return redirect(url_for('trash_bin_staff'))

#         flash("Form restored successfully!", "success")
#         return redirect(url_for('trash_bin_staff'))

#     except Exception as e:
#         app.logger.error("Error restoring form: %s", e, exc_info=True)
#         flash("Unexpected error occurred while restoring the form.", "error")
#         return redirect(url_for('trash_bin_staff'))

# # View / answer form
# from flask import session, render_template
# import json

# @app.route('/answer_form/<int:form_id>')
# def answer_form(form_id):
#     try:
#         # Fetch the form
#         form_resp = supabase.table("forms").select("*").eq("id", form_id).single().execute()
#         if form_resp.error or not form_resp.data:
#             return "Form not found", 404

#         form = form_resp.data

#         # Fetch questions for this form
#         questions_resp = supabase.table("form_questions").select("*").eq("form_id", form_id).execute()
#         if questions_resp.error:
#             return f"Error fetching questions: {questions_resp.error.message}", 500

#         questions = questions_resp.data or []

#         # Attach questions to form
#         form['questions'] = []
#         for q in questions:
#             # Assume 'options' is stored as JSON string
#             options = json.loads(q['options']) if q.get('options') else []
#             form['questions'].append({
#                 "id": q['id'],
#                 "question_text": q['question_text'],
#                 "question_type": q['question_type'],
#                 "options": options
#             })

#         return render_template("Staff_Account/answer_form_staff.html", form=form)

#     except Exception as e:
#         app.logger.error("Error loading form: %s", e, exc_info=True)
#         return "Internal Server Error", 500

# # -------------------------
# # STAFF – FORMS LIST (with search + filter)
# # -------------------------
# from flask import session, request, flash, redirect, url_for, render_template

# @app.route('/staff/forms/list')
# def form_list_staff():
#     # Ensure logged in and staff role
#     if 'user' not in session or session.get('role') != 'staff':
#         flash("Access denied.", "error")
#         return redirect(url_for('login'))

#     search = request.args.get('search', '').strip()
#     filter_status = request.args.get('filter', 'all')

#     try:
#         # Base query
#         query = supabase.table("forms").select("*").eq("is_archived", False)

#         # Search
#         if search:
#             query = query.or_(f"title.ilike.%{search}%," f"description.ilike.%{search}%")

#         # Status filter
#         if filter_status in ["published", "draft"]:
#             query = query.eq("status", filter_status)

#         # Order by title
#         forms_resp = query.order("title", ascending=True).execute()

#         if forms_resp.error:
#             flash(f"Error fetching forms: {forms_resp.error.message}", "error")
#             forms = []
#         else:
#             forms = forms_resp.data or []

#         return render_template(
#             "Staff_Account/form_list_staff.html",
#             forms=forms,
#             search=search,
#             filter_status=filter_status
#         )

#     except Exception as e:
#         app.logger.error("Error fetching staff forms: %s", e, exc_info=True)
#         flash("Internal Server Error", "error")
#         return redirect(url_for("staff_dashboard"))

# # -------------------------
# # USER PROFILE
# # -------------------------
# @app.context_processor
# def inject_user():
#     from flask import session
#     user = None

#     if 'user_id' in session:
#         try:
#             # Fetch user from Supabase
#             response = supabase.table("users").select("*").eq("id", session['user_id']).single().execute()
#             if response.error:
#                 app.logger.error("Supabase error fetching user: %s", response.error.message)
#             else:
#                 user = response.data
#         except Exception as e:
#             app.logger.error("Exception fetching user from Supabase: %s", e, exc_info=True)

#     return dict(user=user)

# # -------------------------
# # LOGOUT
# # -------------------------
# @app.route('/logout')
# def logout():
#     session.clear()
#     flash("You have been logged out.", "info")
#     return redirect(url_for('login'))


# # -------------------------
# # RUN APP
# # -------------------------
# if __name__ == '__main__':
#     app.run(debug=True)
