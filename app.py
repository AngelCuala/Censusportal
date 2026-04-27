from flask import Flask, render_template, redirect, url_for, request, session, flash, json
import mysql.connector
from werkzeug.security import check_password_hash, generate_password_hash
import random
import smtplib
from datetime import datetime, timedelta
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from flask_mail import Mail, Message
import uuid
from flask import Flask, request, jsonify, session
from datetime import datetime
from functools import wraps 


app = Flask(__name__)
app.secret_key = "supersecretkey"


# -------------------------
# DATABASE CONNECTION
# -------------------------
def get_db_connection():
    conn = mysql.connector.connect(
        host='localhost',
        user='root',
        password='angel_cuala15',
        database='Accounts'
    )
    return conn

# -------------------------
# HOME REDIRECT
# -------------------------
@app.route('/')
def home():
    return redirect(url_for('login'))

# -------------------------
# Flask-Mail config
# -------------------------

app.config['MAIL_SERVER'] = 'smtp.gmail.com'
app.config['MAIL_PORT'] = 587
app.config['MAIL_USE_TLS'] = True
app.config['MAIL_USERNAME'] = 'angelcuala9009@gmail.com'
app.config['MAIL_PASSWORD'] = 'ebjd ztju effv yvqu'  # use App Password
mail = Mail(app)


# -------------------------
# LOGIN ROUTE
# -------------------------

@app.route('/login', methods=['GET','POST'])
def login():
    if request.method == 'POST':
        email = request.form.get('email')
        password = request.form.get('password')

        if not email or not password:
            flash("Please fill in all fields.", "error")
            return redirect(url_for('login'))

        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM users WHERE email = %s", (email,))
        user = cursor.fetchone()

        if user and check_password_hash(user['password'], password):
            # Admin requires OTP
            if user['role'] == 'admin':
                # Generate OTP
                otp_code = str(random.randint(100000, 999999))
                expires_at = datetime.now() + timedelta(minutes=5)  # OTP valid for 5 minutes

                # Insert OTP into table
                cursor.execute("""
                    INSERT INTO admin_otp (admin_id, otp_code, expires_at, is_used)
                    VALUES (%s, %s, %s, 0)
                """, (user['id'], otp_code, expires_at))
                conn.commit()

                # Send OTP via email
                msg = Message(
                    "Your Admin OTP",
                    sender="youremail@gmail.com",
                    recipients=[email]
                )
                msg.body = f"Your OTP is: {otp_code}. It expires in 5 minutes."
                mail.send(msg)

                # Store pending admin in session
                session['pending_admin_id'] = user['id']

                cursor.close()
                conn.close()
                return redirect(url_for('verify_admin_otp'))
            
            cursor.execute("SELECT * FROM users WHERE email=%s", (email,))
            user = cursor.fetchone()

            if not user:
                flash("Email not found.", "error")
                return redirect(url_for('login'))

            if user['status'] == 'pending':
                flash("Your account is still pending approval by the admin.", "error")
                return redirect(url_for('login'))

            # Staff users
            if user['role'] == 'staff':
                session['user'] = {
                    "id": user['id'],
                    "first_name": user['first_name'],
                    "email": user['email'],
                    "role": user['role']
                }

            session['role'] = user['role'] 
            session['user_id'] = user['id']
            cursor.close()
            conn.close()
            if user['role'] == 'staff':
                return redirect(url_for('dashboard_staff'))
        else:
            flash("Incorrect email or password.", "error")
            return redirect(url_for('login'))
    return render_template('auth.html', mode='login')

@app.route('/pending_users')
def pending_users():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT * FROM users WHERE status = 'pending'")
    pending = cursor.fetchall()
    cursor.close()
    conn.close()

    return render_template('Admin_Account/pending_users.html', users=pending)

# -------------------------
# SIGNUP
# -------------------------
@app.route('/signup', methods=['GET', 'POST'])
def signup():
    if request.method == 'POST':

        # Collect input fields
        fname = request.form.get('fname', '').strip()
        mname = request.form.get('mname', '').strip()
        lname = request.form.get('lname', '').strip()
        email = request.form.get('email', '').strip()
        password = request.form.get('password', '')

        if not fname or not lname or not email or not password:
            flash("Please fill in all required fields.", "error")
            return redirect(url_for('signup'))

        # FULL NAME COMBINATION
        full_name = f"{fname} {mname + ' ' if mname else ''}{lname}"

        # Hash password
        hashed = generate_password_hash(password)

        conn = get_db_connection()
        cursor = conn.cursor()

        try:
            # Insert into USERS table (default staff, pending approval)
            cursor.execute("""
                INSERT INTO users (first_name, middle_name, last_name, email, password, role, status)
                VALUES (%s, %s, %s, %s, %s, 'staff', 'pending')
            """, (fname, mname, lname, email, hashed))

            conn.commit()
            flash("Account created successfully! Wait for admin approval before logging in.", "success")

        except mysql.connector.Error as err:
            flash("Email already exists. Try another email.", "error")

        finally:
            cursor.close()
            conn.close()

        return redirect(url_for('login'))

    return render_template('auth.html', mode='signup')



#---------------
# ADMIN LOGIN
#---------------
@app.route('/admin_login', methods=['GET', 'POST'])
def admin_login():
    if request.method == 'POST':
        email = request.form.get('email')
        password = request.form.get('password')

        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM users WHERE email=%s AND role='admin'", (email,))
        admin = cursor.fetchone()

        if not admin:
            flash("Admin not found", "error")
            cursor.close()
            conn.close()
            return redirect(url_for('admin_login'))

        # check password
        if not check_password_hash(admin['password'], password):
            flash("Incorrect password", "error")
            cursor.close()
            conn.close()
            return redirect(url_for('admin_login'))
        
        session['user'] = {
            "id": admin['id'],
            "first_name": admin['first_name'],
            "last_name": admin['last_name'],
            "email": admin['email'],
            "role": admin['role']
        }

        # Save pending admin ID in session for OTP step
        session['pending_admin_id'] = admin['id']

        # Generate OTP
        otp = str(random.randint(100000, 999999))
        expires_at = datetime.now() + timedelta(minutes=5)

        cursor.execute("INSERT INTO admin_otp (admin_id, otp_code, expires_at) VALUES (%s, %s, %s)",
                       (admin['id'], otp, expires_at))
        conn.commit()
        cursor.close()
        conn.close()

        # Send OTP email
        send_admin_otp(admin['email'], otp)

        return redirect(url_for('verify_admin_otp'))

    return render_template('Admin_Account/admin_login.html')


def send_admin_otp(to_email, otp):
    sender = "angelcuala9009l@gmail.com"
    sender_password = "epxe tolj gzvz zbgx"  # use app password
    subject = "Admin OTP Verification"
    body = f"Your admin login OTP is: {otp}"

    msg = MIMEMultipart()
    msg["From"] = sender
    msg["To"] = to_email
    msg["Subject"] = subject
    msg.attach(MIMEText(body, "plain"))

    try:
        server = smtplib.SMTP("smtp.gmail.com", 587)
        server.starttls()
        server.login(sender, sender_password)
        server.send_message(msg)
        server.quit()
        print("OTP sent successfully!")
    except Exception as e:
        print("Email error:", e)

@app.route('/verify_admin_otp', methods=['GET', 'POST'])
def verify_admin_otp():
    if 'pending_admin_id' not in session:
        flash("Please login first", "error")
        return redirect(url_for('login'))

    admin_id = session['pending_admin_id']
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT email FROM users WHERE id=%s", (admin_id,))
    admin = cursor.fetchone()
    admin_email = admin['email']

    if request.method == 'POST':
        entered_otp = request.form.get('otp')

        cursor.execute("""
            SELECT * FROM admin_otp
            WHERE admin_id=%s AND otp_code=%s AND is_used=0
            ORDER BY id DESC LIMIT 1
        """, (admin_id, entered_otp))
        otp_row = cursor.fetchone()

        if not otp_row or datetime.now() > otp_row['expires_at']:
            flash("Invalid or expired OTP", "error")
            cursor.close()
            conn.close()
            return redirect(url_for('verify_admin_otp'))

        # Mark OTP used
        cursor.execute("UPDATE admin_otp SET is_used=1 WHERE id=%s", (otp_row['id'],))
        conn.commit()

        # Log admin in
        cursor.execute("SELECT * FROM users WHERE id=%s", (admin_id,))
        admin_details = cursor.fetchone()
        session['user'] = admin_details['email']
        session['role'] = 'admin'
        session['user_id'] = admin_details['id']

        del session['pending_admin_id']
        cursor.close()
        conn.close()
        return redirect(url_for('dashboard_admin'))

    cursor.close()
    conn.close()
    return render_template('Admin_Account/verify_admin_otp.html', email=admin_email)


@app.route('/resend_admin_otp', methods=['POST'])
def resend_admin_otp():
    if 'pending_admin_id' not in session:
        flash("Please login first.", "error")
        return redirect(url_for('admin_login'))

    admin_id = session['pending_admin_id']
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT email FROM users WHERE id=%s", (admin_id,))
    admin = cursor.fetchone()
    admin_email = admin['email']

    # Generate new OTP
    otp = str(random.randint(100000, 999999))
    expires_at = datetime.now() + timedelta(minutes=5)
    cursor.execute("INSERT INTO admin_otp (admin_id, otp_code, expires_at) VALUES (%s, %s, %s)",
                   (admin_id, otp, expires_at))
    conn.commit()
    cursor.close()
    conn.close()

    # Send OTP email
    send_admin_otp(admin_email, otp)
    flash("A new OTP has been sent to your email.", "info")
    return redirect(url_for('verify_admin_otp'))


@app.route('/user_list')
def user_list():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # NEW QUERY: Fetch users + their team name + date joined
    cursor.execute("""
        SELECT 
            u.id,
            u.first_name,
            u.last_name,
            u.email,
            u.role,
            u.status,
            u.approved_at AS created_at,
            t.team_name
        FROM users u
        LEFT JOIN team_members tm ON u.id = tm.user_id
        LEFT JOIN teams t ON tm.team_id = t.id
        WHERE u.status != 'deleted'
        ORDER BY u.approved_at DESC
    """)

    users = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template('Admin_Account/user_list.html', users=users)

@app.route('/approve_user/<int:user_id>')
def approve_user(user_id):
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("""
        UPDATE users 
        SET status = 'approved', approved_at = NOW()
        WHERE id = %s
    """, (user_id,))
    conn.commit()
    cursor.close()
    conn.close()

    flash("User approved successfully!", "success")
    return redirect(url_for('pending_users'))


# -------------------------
# DASHBOARD Admin
# -------------------------
@app.route('/admin/dashboard')
def dashboard_admin():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch user info
    user_email = session.get('user')  # assuming session['user'] stores email
    cursor.execute("SELECT * FROM users WHERE email = %s", (user_email,))
    user = cursor.fetchone()  # this will be a dict with keys like first_name, last_name, id, etc.

    # Total Residents
    cursor.execute("SELECT COUNT(*) AS total_residents FROM respondents")
    total_residents = cursor.fetchone()['total_residents']

    # Total Forms Created
    cursor.execute("SELECT COUNT(*) AS total_forms FROM forms")
    total_forms = cursor.fetchone()['total_forms']

    # Active Teams
    cursor.execute("SELECT COUNT(*) AS active_teams FROM teams")
    active_teams = cursor.fetchone()['active_teams']

    # Response Rate
    total_submissions = total_residents
    response_rate = round((total_submissions / total_forms * 100) if total_forms else 0, 2)

    # Sex distribution
    cursor.execute("SELECT sex, COUNT(*) AS count FROM respondents GROUP BY sex")
    sex_data = cursor.fetchall()

    # Employment status
    cursor.execute("SELECT employment_status, COUNT(*) AS count FROM respondents GROUP BY employment_status")
    employment_data = cursor.fetchall()

    # Age distribution
    cursor.execute("""
        SELECT 
            SUM(CASE WHEN age BETWEEN 0 AND 17 THEN 1 ELSE 0 END) AS age_0_17,
            SUM(CASE WHEN age BETWEEN 18 AND 30 THEN 1 ELSE 0 END) AS age_18_30,
            SUM(CASE WHEN age BETWEEN 31 AND 45 THEN 1 ELSE 0 END) AS age_31_45,
            SUM(CASE WHEN age BETWEEN 46 AND 60 THEN 1 ELSE 0 END) AS age_46_60,
            SUM(CASE WHEN age >= 61 THEN 1 ELSE 0 END) AS age_61_plus
        FROM respondents
    """)
    age_data = cursor.fetchone()

    # Recent 10 activities
    cursor.execute("""
        SELECT a.*, u.first_name, u.last_name 
        FROM team_activities a
        JOIN users u ON a.user_id = u.id
        ORDER BY a.timestamp DESC
        LIMIT 10
    """)
    recent_activities = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template(
        'Admin_Account/dashboard_admin.html',
        user=user,  # pass the user here
        total_residents=total_residents,
        total_forms=total_forms,
        active_teams=active_teams,
        response_rate=response_rate,
        sex_data=sex_data,
        employment_data=employment_data,
        age_data=age_data,
        recent_activities=recent_activities
    )

def log_activity(user_id, action):
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO team_activities (user_id, action) VALUES (%s, %s)",
        (user_id, action)
    )
    conn.commit()
    cursor.close()
    conn.close()


# -----------------DASHBOARD Staff-----------------------
@app.route('/dashboard_staff')
def dashboard_staff():
    user_session = session.get('user')

    if not user_session or user_session.get('role', '').strip().lower() != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    user_id = user_session['id']
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch full user info from DB
    cursor.execute("SELECT * FROM users WHERE id=%s", (user_id,))
    user = cursor.fetchone()

    # Count total submitted forms by this staff
    cursor.execute("""
        SELECT COUNT(*) AS completed_count 
        FROM submitted_forms 
        WHERE user_id=%s AND status='completed'
    """, (user_id,))
    completed_count = cursor.fetchone()['completed_count']

    # Count number of teams this staff belongs to
    cursor.execute("SELECT COUNT(*) AS team_count FROM team_members WHERE user_id=%s", (user_id,))
    team_count = cursor.fetchone()['team_count']

    # Fetch recent activities for this staff
    cursor.execute("""
        SELECT *, item_name AS details 
        FROM team_activities
        WHERE user_id=%s
        ORDER BY timestamp DESC
        LIMIT 10
    """, (user_id,))
    recent_logs = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template(
        'Staff_Account/dashboard_staff.html',
        user=user,  # now includes created_at and last_login
        completed_count=completed_count,
        team_count=team_count,
        recent_logs=recent_logs
    )

def log_activity(user_id, action, item_type='form', item_name=None):
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO team_activities (user_id, action, item_type, item_name) VALUES (%s, %s, %s, %s)",
        (user_id, action, item_type, item_name)
    )
    conn.commit()
    cursor.close()
    conn.close()

# ---------------------------DASHBOARD Brgy-------------------------
@app.route('/dashboard_brgy')
def dashboard_brgy():
    if 'user' not in session or session.get('role') != 'brgy_staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))
    return render_template('Brgy_Staff_Account/dashboard_brgy.html', user=session.get('user'))


# -------------------------
# PROFILE PAGE
# -------------------------
@app.route('/profile')
def profile():
    if 'user' not in session:
        flash("Please log in first.", "error")
        return redirect(url_for('login'))

    # Assuming `session['user']` is a dictionary with user info
    user = session.get('user')  

    return render_template('Admin_Account/profile.html', user=user)


@app.route('/edit_profile', methods=['GET', 'POST'])
def edit_profile():
    if 'user' not in session:
        flash("Please log in first.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # session['user'] contains the email string
    user_email = session['user']  

    # Fetch the user info from database
    user_dict = session.get('user')
    user_email = user_dict.get('email')
    cursor.execute("SELECT * FROM users WHERE email=%s", (user_email,))
    user = cursor.fetchone()

    if not user:
        flash("User not found.", "error")
        return redirect(url_for('login'))

    if request.method == 'POST':
        # Get updated form data
        first_name = request.form.get('first_name')
        middle_name = request.form.get('middle_name')
        last_name = request.form.get('last_name')
        email = request.form.get('email')

        # Update the user in the database
        cursor.execute("""
            UPDATE users 
            SET first_name=%s, middle_name=%s, last_name=%s, email=%s
            WHERE id=%s
        """, (first_name, middle_name, last_name, email, user['id']))
        conn.commit()

        # Update session so templates show new data
        session['user'] = email

        flash("Profile updated successfully!", "success")
        return redirect(url_for('profile'))

    cursor.close()
    conn.close()

    # Render the edit profile template
    return render_template('Admin_Account/edit_profile.html', user=user)

@app.route('/edit_profile_staff', methods=['GET', 'POST'])
def edit_profile_staff():
    if 'user' not in session:
        flash("Please log in first.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # session['user'] contains a dict with staff info
    user_dict = session.get('user')
    user_email = user_dict.get('email')  # get staff email
    cursor.execute("SELECT * FROM users WHERE email=%s", (user_email,))
    user = cursor.fetchone()

    if not user:
        flash("Staff user not found.", "error")
        return redirect(url_for('login'))

    if request.method == 'POST':
        # Get updated form data
        first_name = request.form.get('first_name')
        middle_name = request.form.get('middle_name')
        last_name = request.form.get('last_name')
        email = request.form.get('email')

        # Update the staff user in the database
        cursor.execute("""
            UPDATE users 
            SET first_name=%s, middle_name=%s, last_name=%s, email=%s
            WHERE id=%s
        """, (first_name, middle_name, last_name, email, user['id']))
        conn.commit()

        # Update session so templates show new data
        session['user']['email'] = email
        session['user']['first_name'] = first_name
        session['user']['middle_name'] = middle_name
        session['user']['last_name'] = last_name

        flash("Profile updated successfully!", "success")
        return redirect(url_for('dashboard_staff'))

    cursor.close()
    conn.close()

    # Render the staff edit profile template
    return render_template('Staff_Account/edit_profile_staff.html', user=user)


# -------------------------
# TEAMS PAGES
# -------------------------

@app.route('/teams')
def teams():
    if 'user' not in session or session.get('role') != 'admin':
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get all teams
    cursor.execute("SELECT * FROM teams")
    teams = cursor.fetchall()

    for team in teams:
        # Members
        cursor.execute("""
            SELECT u.id, u.first_name, u.last_name, u.email
            FROM users u
            JOIN team_members tm ON u.id = tm.user_id
            WHERE tm.team_id = %s
        """, (team['id'],))

        members = cursor.fetchall()
        team['members'] = members
        team['members_count'] = len(members)

        # Leader
        if team.get('leader_id'):
            cursor.execute("SELECT first_name, last_name FROM users WHERE id=%s", (team['leader_id'],))
            leader = cursor.fetchone()
            team['leader_name'] = f"{leader['first_name']} {leader['last_name']}" if leader else "N/A"
        else:
            team['leader_name'] = "N/A"

    # Unique members count (prevents duplicates in stats)
    cursor.execute("SELECT DISTINCT user_id FROM team_members")
    unique_member_ids = [row['user_id'] for row in cursor.fetchall()]
    total_members_count = len(unique_member_ids)

    cursor.close()
    conn.close()

    # Stats dictionary (removed active_teams)
    stats = {
        'total_teams': len(teams),
        'total_members': total_members_count
    }

    return render_template('Admin_Account/teams.html', teams=teams, stats=stats)

@app.route('/teams/create', methods=['GET', 'POST'])
def create_team():
    if 'user' not in session or session.get('role') != 'admin':
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # ===============================
    # POST — CREATE TEAM
    # ===============================
    if request.method == 'POST':
        try:
            team_name = request.form['team_name']
            selected_members = request.form.getlist('members[]')
            leader_id = request.form['leader']

            # --------------------------------------
            # VALIDATION — PREVENT DUPLICATE USERS
            # --------------------------------------

            # Get all assigned members
            cursor.execute("SELECT user_id FROM team_members")
            assigned_users = {str(row['user_id']) for row in cursor.fetchall()}

            # Get all assigned leaders
            cursor.execute("SELECT leader_id FROM teams WHERE leader_id IS NOT NULL")
            assigned_leaders = {str(row['leader_id']) for row in cursor.fetchall()}

            # Validate members
            for member_id in selected_members:
                if member_id in assigned_users:
                    flash("One or more selected members already belong to another team.", "error")
                    cursor.close()
                    conn.close()
                    return redirect(url_for('create_team'))

            # Validate leader (cannot already be a member or a leader)
            if leader_id in assigned_users:
                flash("Selected leader is already assigned to another team.", "error")
                cursor.close()
                conn.close()
                return redirect(url_for('create_team'))

            # Ensure leader is also a team member
            if leader_id in assigned_leaders:
                flash("Selected leader already leads another team.", "error")
                cursor.close()
                conn.close()
                return redirect(url_for('create_team'))

            # --------------------------------------
            # GENERATE TEAM ID
            # --------------------------------------
            cursor.execute("SELECT COUNT(*) AS count FROM teams")
            count = cursor.fetchone()['count'] + 1
            generated_team_id = f"T{count:03}"

            # --------------------------------------
            # INSERT TEAM
            # --------------------------------------
            cursor.execute("""
                INSERT INTO teams (team_id, team_name, leader_id)
                VALUES (%s, %s, %s)
            """, (generated_team_id, team_name, leader_id))
            new_team_id = cursor.lastrowid

            # Insert team members
            for user_id in selected_members:
                cursor.execute("""
                    INSERT INTO team_members (team_id, user_id)
                    VALUES (%s, %s)
                """, (new_team_id, user_id))

            conn.commit()
            flash("Team created successfully!", "success")
            return redirect(url_for('teams'))

        except Exception as e:
            conn.rollback()
            print("create_team error:", repr(e))
            flash("An error occurred while creating the team. Check server logs.", "error")
            return redirect(url_for('create_team'))

        finally:
            cursor.close()
            conn.close()

    # ===============================
    # GET — LOAD CREATE TEAM PAGE
    # ===============================
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT id, first_name, last_name, email FROM users WHERE role != 'admin'")
    users = cursor.fetchall()
    cursor.close()
    conn.close()

    return render_template('Admin_Account/create_team.html', users=users)


@app.route('/teams/edit/<int:team_id>', methods=['GET', 'POST'])
def edit_team(team_id):
    if 'user' not in session or session.get('role') != 'admin':
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # ===============================
    # POST — SAVE CHANGES
    # ===============================
    if request.method == 'POST':
        team_name = request.form.get('team_name', '').strip()
        leader_id = request.form.get('leader') or None
        member_ids = request.form.getlist('members[]')

        # Debug logs
        print("=== POST RECEIVED ===")
        print("Team name:", team_name)
        print("Leader:", leader_id)
        print("Members:", member_ids)

        # -------------------------------
        # VALIDATION: PREVENT DUPLICATE MEMBERS & LEADERS
        # -------------------------------
        # All members assigned to other teams (excluding current team)
        cursor.execute("SELECT user_id FROM team_members WHERE team_id != %s", (team_id,))
        assigned_users = {str(row['user_id']) for row in cursor.fetchall()}

        # All leaders assigned to other teams (excluding current team)
        cursor.execute("SELECT leader_id FROM teams WHERE id != %s AND leader_id IS NOT NULL", (team_id,))
        assigned_leaders = {str(row['leader_id']) for row in cursor.fetchall()}

        # Check member conflicts
        for user_id in member_ids:
            if user_id in assigned_users:
                flash("One or more selected members already belong to another team.", "error")
                cursor.close()
                conn.close()
                return redirect(url_for('edit_team', team_id=team_id))

        # Check leader conflicts
        if leader_id and (leader_id in assigned_users or leader_id in assigned_leaders):
            flash("Selected leader is already assigned to another team.", "error")
            cursor.close()
            conn.close()
            return redirect(url_for('edit_team', team_id=team_id))

        # Ensure leader is part of the members list
        if leader_id and leader_id not in member_ids:
            member_ids.append(leader_id)

        # -------------------------------
        # SAVE CHANGES
        # -------------------------------
        try:
            # Update team
            cursor.execute("""
                UPDATE teams 
                SET team_name = %s, leader_id = %s
                WHERE id = %s
            """, (team_name, leader_id, team_id))

            # Delete old members and insert new members
            cursor.execute("DELETE FROM team_members WHERE team_id = %s", (team_id,))
            for uid in member_ids:
                cursor.execute("""
                    INSERT INTO team_members (team_id, user_id)
                    VALUES (%s, %s)
                """, (team_id, uid))

            conn.commit()
            flash("Team updated successfully!", "success")
            return redirect(url_for('teams'))

        except Exception as e:
            conn.rollback()
            print("ERROR updating team:", repr(e))
            flash("Save failed. Check server logs.", "error")
            return redirect(url_for('edit_team', team_id=team_id))

        finally:
            cursor.close()
            conn.close()

    # ===============================
    # GET — LOAD FORM
    # ===============================
    cursor.execute("SELECT * FROM teams WHERE id = %s", (team_id,))
    team = cursor.fetchone()

    cursor.execute("SELECT id, first_name, last_name, email FROM users WHERE role != 'admin'")
    users = cursor.fetchall()

    cursor.execute("SELECT user_id FROM team_members WHERE team_id = %s", (team_id,))
    current_member_ids = [row['user_id'] for row in cursor.fetchall()]

    cursor.close()
    conn.close()

    return render_template(
        'Admin_Account/edit_team.html',
        team=team,
        users=users,
        current_member_ids=current_member_ids
    )

@app.route('/teams_staff')
def teams_staff():
    # Get user from session
    user = session.get('user')
    if not user or user.get('role') != 'staff':
        flash("Access denied")
        return redirect(url_for('login'))

    user_id = user['id']

    # Connect to DB
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch full info if needed
    cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))
    user_full = cursor.fetchone()

    # Find the team
    cursor.execute("""
        SELECT t.id, t.team_id, t.team_name, t.leader_id
        FROM teams t
        JOIN team_members tm ON t.id = tm.team_id
        WHERE tm.user_id = %s
    """, (user_id,))
    team = cursor.fetchone()

    # If no team
    if not team:
        cursor.close()
        conn.close()
        return render_template(
            'Staff_Account/teams_staff.html',
            user=user,
            team=None,
            members=[]
        )

    # Get members of the team
    cursor.execute("""
        SELECT u.id, u.first_name, u.last_name, u.email
        FROM users u
        JOIN team_members tm ON u.id = tm.user_id
        WHERE tm.team_id = %s
    """, (team['id'],))

    members = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template(
        'Staff_Account/teams_staff.html',
        user=user,
        team=team,
        members=members
    )

#----------------------
#      Delete Teams
#----------------------
@app.route('/delete_team/<int:team_id>', methods=['POST'])
def delete_team(team_id):
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    deleted_by = session.get('email')
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get team info
    cursor.execute("SELECT * FROM teams WHERE id = %s", (team_id,))
    team = cursor.fetchone()
    if not team:
        flash("Team not found.", "error")
        cursor.close()
        conn.close()
        return redirect(url_for('teams'))

    cursor.execute("SELECT u.id, u.first_name, u.last_name FROM users u JOIN team_members tm ON u.id = tm.user_id WHERE tm.team_id=%s", (team_id,))
    members = cursor.fetchall()
    members_json = json.dumps(members)

    # Move team to trash
    cursor.execute("""
        INSERT INTO trash (item_id, type, name, description, deleted_by)
        VALUES (%s, %s, %s, %s, %s)
    """, (
        team['id'],
        'team',
        team['team_name'],
        members_json,  # save members in description
        deleted_by
    ))

    # Delete team members
    cursor.execute("DELETE FROM team_members WHERE team_id = %s", (team_id,))
    # Delete team itself
    cursor.execute("DELETE FROM teams WHERE id = %s", (team_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Team moved to Trash Bin!", "success")
    return redirect(url_for('teams'))


# -------------------------
# FORM BUILDER PAGES
# -------------------------
# ---------------require role----------------
def require_role(role):
    """
    Check if current session user has the required role.
    Returns True if role matches, False otherwise.
    """
    if 'role' not in session:
        return False
    return session.get('role') == role

# ---------------------FORM BUILDER ADMIN-------------------
@app.route('/form_builder')
def form_builder():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    db = None
    try:
        leader_id = request.form['leader']
        db = get_db_connection()
        cur = db.cursor(dictionary=True)

        cur.execute("""
            SELECT f.*, u.email AS creator_email, u.first_name, u.last_name
            FROM forms f
            LEFT JOIN users u ON u.id = f.created_by
            WHERE f.is_archived = 0
            ORDER BY f.created_at DESC
        """)
        forms = cur.fetchall()
        cur.close()
        db.close()
        return render_template('Admin_Account/form_builder.html', forms=forms)

    except Exception as e:
        # Log full exception for debugging
        app.logger.error("Error loading form_builder: %s", e, exc_info=True)
        if db:
            try:
                db.close()
            except:
                pass
        flash("An error occurred while loading forms. Check server logs for details.", "error")
        # Return an empty list so template can still render
        return render_template('Admin_Account/form_builder.html', forms=[])

@app.route('/edit_form/<int:form_id>', methods=['GET', 'POST'])
def edit_form(form_id):
    user_role = session.get('role', '').strip().lower()
    if "user_id" not in session:
        return redirect(url_for("login"))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch the form
    cursor.execute("SELECT * FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()

    if not form:
        cursor.close()
        conn.close()
        flash("Form not found.", "error")
        return redirect(url_for("dashboard_staff"))

    # Fetch associated questions
    cursor.execute("SELECT * FROM form_questions WHERE form_id = %s ORDER BY id ASC", (form_id,))
    questions = cursor.fetchall()

    if request.method == "POST":
        # Save edits
        new_title = request.form.get("title")
        new_description = request.form.get("description")

        cursor.execute("""
            UPDATE forms
            SET title = %s, description = %s
            WHERE id = %s
        """, (new_title, new_description, form_id))
        conn.commit()
        cursor.close()
        conn.close()

        role = session.get("role")
        if role == "staff":
            return redirect(url_for("dashboard_staff"))
        elif role == "admin":
            return redirect(url_for("dashboard_admin"))
        elif role == "brgy":
            return redirect(url_for("dashboard_brgy"))
        else:
            return redirect(url_for("login"))

    # Convert form + questions to JSON for template
    existing_form = {
        "id": form['id'],
        "title": form['title'],
        "description": form['description'],
        "questions": [
            {
                "question_text": q['question_text'],
                "question_type": q['question_type'],
                "is_required": bool(q['is_required'])
            } for q in questions
        ]
    }

    cursor.close()
    conn.close()

    return render_template(
        "Admin_Account/edit_form.html", form=form)

#----------------
# FORM BUILDER STAFF
#----------------
# Staff: list all their forms
@app.route('/form_builder_staff')
def form_builder_staff():
    # Ensure logged in and role is staff
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor(dictionary=True)

    # Get current staff id
    cur.execute("SELECT id FROM users WHERE email = %s", (session['user'],))
    staff_row = cur.fetchone()
    
    if not staff_row:
        flash("User not found.", "error")
        cur.close()
        db.close()
        return redirect(url_for('login'))
    
    staff_id = staff_row['id']

    # Fetch forms with answered status, sorted alphabetically
    cur.execute("""
    SELECT f.*, 
           u.email AS creator_email,
           EXISTS (
               SELECT 1 FROM form_answers fa 
               WHERE fa.form_id = f.id AND fa.user_id = %s
           ) AS answered
    FROM forms f
    LEFT JOIN users u ON u.id = f.created_by
    WHERE f.is_archived = 0
    ORDER BY f.title ASC
""", (staff_id,))

    forms = cur.fetchall()

    cur.close()
    db.close()

    return render_template('Staff_Account/form_builder_staff.html', forms=forms)

# Show public list of forms (all users can see)
@app.route('/forms')
def forms_list():
    if 'user' not in session:
        flash("Please log in.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor(dictionary=True)
    cur.execute("""
        SELECT f.*, u.email AS creator_email 
        FROM forms f 
        LEFT JOIN users u ON u.id = f.created_by 
        ORDER BY f.title ASC
    """)
    forms = cur.fetchall()
    cur.close()
    db.close()
    
    return render_template('forms_list.html', forms=forms)

@app.route('/staff/forms/create', methods=['POST'])
def create_form_staff():
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    title = request.form.get("title")
    description = request.form.get("description")
    fields_json = request.form.get("fields_json")  # JSON string from form builder

    if not title:
        flash("Form title is required.", "error")
        return redirect(url_for('form_builder_staff'))

    db = get_db_connection()
    cur = db.cursor()

    # Get the creator user ID
    cur.execute("SELECT id FROM users WHERE email = %s", (session['user'],))
    creator_row = cur.fetchone()

    if not creator_row:
        flash("User not found.", "error")
        cur.close()
        db.close()
        return redirect(url_for('form_builder_staff'))

    creator_id = creator_row[0]

    # Insert new form to the database
    cur.execute("""
        INSERT INTO forms (title, description, fields, created_by, created_at)
        VALUES (%s, %s, %s, %s, NOW())
    """, (title, description, fields_json, creator_id))

    db.commit()
    cur.close()
    db.close()

    flash("Form created successfully!", "success")
    return redirect(url_for('form_builder_staff'))


@app.route('/staff/forms/create', methods=['POST'])
def create_form():
    if 'user' not in session or session.get('role') != 'staff':
        flash("Unauthorized access")
        return redirect(url_for('login'))

    title = request.form.get("title")
    description = request.form.get("description")
    fields = request.form.get("fields_json")  # Your form builder should send JSON

    conn = get_db_connection()
    cursor = conn.cursor()

    cursor.execute("""
        INSERT INTO forms (title, description, fields, created_by)
        VALUES (%s, %s, %s, %s)
    """, (title, description, fields, session.get("email")))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Form created successfully!")
    return redirect(url_for('form_builder_staff'))

#---------------------SAVE FORM--------
@app.route('/form_builder_staff/save', methods=['POST'])
def save_form_staff():
    data = request.get_json(force=True, silent=True)
    if not data:
        return {"success": False, "error": "No JSON body received"}, 400

    if 'user_id' not in session:
        return {"success": False, "error": "Not logged in"}, 403

    form_id = data.get('id')  # Optional: if editing
    title = data.get('title', '').strip()
    description = data.get('description', '').strip()
    questions = data.get('questions', [])

    if not title:
        return {"success": False, "error": "Title is required"}, 400

    db = get_db_connection()
    cur = db.cursor()

    try:
        if form_id:
            # Update existing form
            cur.execute("UPDATE forms SET title=%s, description=%s WHERE id=%s", (title, description, form_id))
            # Delete old questions
            cur.execute("DELETE FROM form_questions WHERE form_id=%s", (form_id,))
        else:
            # Create new form
            cur.execute("INSERT INTO forms (title, description, created_by) VALUES (%s,%s,%s)",
                        (title, description, session['user_id']))
            form_id = cur.lastrowid

        # Insert questions
        for q in questions:
            q_text = q.get('question_text') or q.get('questionText') or ''
            q_type = q.get('question_type') or q.get('type') or 'short'
            is_required = bool(q.get('is_required') or q.get('required', False))
            cur.execute("""
                INSERT INTO form_questions (form_id, question_text, question_type, is_required)
                VALUES (%s, %s, %s, %s)
            """, (form_id, q_text, q_type, is_required))

        db.commit()
        cur.close()
        db.close()
        return {"success": True, "form_id": form_id}, 200

    except Exception as e:
        db.rollback()
        cur.close()
        db.close()
        app.logger.error("Error saving form: %s", e, exc_info=True)
        return {"success": False, "error": str(e)}, 500
    
@app.route('/edit_form/<int:form_id>/save', methods=['POST'])
def save_edit_form(form_id):
    if "user_id" not in session:
        return {"success": False, "error": "Not logged in"}, 401

    data = request.get_json()

    title = data.get("title", "").strip()
    description = data.get("description", "").strip()
    questions = data.get("questions", [])

    conn = get_db_connection()
    cursor = conn.cursor()

    # Update form table
    cursor.execute("""
        UPDATE forms SET title=%s, description=%s WHERE id=%s
    """, (title, description, form_id))

    # Delete old questions
    cursor.execute("DELETE FROM questions WHERE form_id=%s", (form_id,))

    # Insert new questions
    for q in questions:
        cursor.execute("""
            INSERT INTO questions (form_id, question_text, question_type, is_required)
            VALUES (%s, %s, %s, %s)
        """, (form_id, q['question_text'], q['question_type'], int(q['is_required'])))

    conn.commit()
    cursor.close()
    conn.close()

    return {"success": True}
#-----------------Submit Form---------------
@app.route('/submit_form', methods=['POST'])
def submit_form():
    data = request.form

    respondent_id = request.form.get("respondent_id")
    resident_id = request.form.get("resident_id")
    last_name = data.get('lastName')
    first_name = data.get('firstName')
    middle_name = data.get('middleName')
    ext_name = data.get('extName')
    dob = request.form.get("dob") or None
    date_of_interview = request.form.get("date_of_interview") or None
    age = request.form.get("age")
    age = int(age) if age and age.isdigit() else None
    raw_sex = data.get('sex', '').strip()

    valid_sex_values = {
        'male': 'Male',
        'female': 'Female',
        'lgbtq+': 'LGBTQ+'
    }

    sex = valid_sex_values.get(raw_sex.lower(), None)

    house_no = data.get('houseNo')
    street_name = data.get('street')
    barangay = data.get('barangay')
    religion = data.get('religion')
    other_religion = data.get('otherReligion')
    contact_no = data.get('contact')
    raw_date = data.get('dateOfInterview', '').strip()
    date_of_interview = raw_date if raw_date != '' else None
    job_type = data.get('jobType')
    employer = data.get('employer')
    employment_status = data.get('employmentStatus')
    work_place_luisiana = True if request.form.get("work_place_luisiana") else False
    work_place_other = True if request.form.get("work_place_other_text") else False  # True if any "other" text is entered
    work_place_other_text = request.form.get("work_place_other_text")  # actual text like "Ibang bayan"
    monthly_income = request.form.get("monthly_income")

    if monthly_income == "" or monthly_income is None:
        monthly_income = None
    else:
        monthly_income = float(monthly_income)

    respondent_id = str(uuid.uuid4())
    resident_id = str(uuid.uuid4())

    # --- Existing insert logic ---
    conn = get_db_connection()
    cursor = conn.cursor()

    cursor.execute("""
        INSERT INTO respondents (
            respondent_id, resident_id, last_name, first_name, middle_name, ext_name, dob, age, sex,
            house_no, street_name, barangay, religion, other_religion, contact_no, date_of_interview,
            job_type, employer, employment_status, work_place_luisiana, work_place_other, work_place_other_text,
            monthly_income
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
    """, (
        respondent_id, resident_id, last_name, first_name, middle_name, ext_name, dob, age, sex,
        house_no, street_name, barangay, religion, other_religion, contact_no, date_of_interview,
        job_type, employer, employment_status, work_place_luisiana, work_place_other, work_place_other_text,
        monthly_income
    ))

    conn.commit()

    # --- New addition: log activity ---
    user = session.get('user')
    if user:  # make sure staff is logged in
        cursor.execute("""
            INSERT INTO team_activities (user_id, action, item_type, item_name)
            VALUES (%s, %s, %s, %s)
        """, (
            user['id'],
            f"Submitted a respondent form for {first_name} {last_name}",
            'form',
            f"{first_name} {last_name}"
        ))
        conn.commit()

        cursor.execute("""
            INSERT INTO submitted_forms (user_id, status, form_title)
            VALUES (%s, %s, %s)
        """, (session['user']['id'], 'completed', 'Respondent Form'))  # Example title

        conn.commit()

        log_activity(session['user']['id'], action="Submitted a form", item_type="form", item_name=f"{first_name} {last_name}")

        cursor.close()
        conn.close()

    flash("Form submitted successfully!", "success")
    return redirect(url_for('view_respondents'))


#------------------VIEW RESPONDENTS----------------------
@app.route('/view_respondents')
def view_respondents():
    user_id = session['user_id']
    user_session = session['user']

    if 'user_id' not in session:
        flash("Please log in first")
        return redirect(url_for('login'))
    
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM respondents ORDER BY created_at DESC")
    respondents = cursor.fetchall()

    # Fetch current user
    cursor.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
    user = cursor.fetchone()


    cursor.close()
    conn.close()

    return render_template('Forms/view_respondents.html', respondents=respondents, user=user)

@app.route('/view_respondents_admin')
def view_respondents_admin():
    if 'user_id' not in session:
        flash("Please log in first")
        return redirect(url_for('login'))
    
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM respondents ORDER BY created_at DESC")
    respondents = cursor.fetchall()

    # Fetch current user
    cursor.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
    user = cursor.fetchone()


    cursor.close()
    conn.close()

    return render_template('Forms/view_respondents_admin.html', respondents=respondents, user=user)


@app.route('/staff/form/<int:form_id>/submissions', methods=['GET'])
def submitted_forms_staff(form_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    # Fetch the form info
    cursor.execute("SELECT * FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()
    
    if not form:
        flash("Form not found.", "error")
        return redirect(url_for('form_builder_staff'))
    
    # Fetch submissions for this form
    cursor.execute("SELECT * FROM submissions WHERE form_id = %s", (form_id,))
    submissions = cursor.fetchall()
    
    return render_template(
        'Staff_Account/submitted_forms_staff.html',
        form=form,
        submissions=submissions
    )

#----------------
#     FORMS
#-----------------

# -----------------------staff forms------------------

@app.route('/staff/forms')
def staff_forms():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM created_forms ORDER BY createdAt DESC")
    forms = cursor.fetchall()

    return render_template('staff_forms_list.html', forms=forms)


@app.route('/staff/form', methods=['GET', 'POST'])
def staff_form():
    if 'user' not in session or session.get('role') != 'staff':
        flash("Unauthorized access")
        return redirect(url_for('login'))
    
    user_id = session['user_id']
    user_session = session['user']

    if request.method == 'POST':
        # ---- Collect general info ----
        general = {
            "lastName": request.form.get("lastName"),
            "firstName": request.form.get("firstName"),
            "middleName": request.form.get("middleName"),
            "extName": request.form.get("extName"),
            "dob": request.form.get("dob"),
            "age": request.form.get("age"),
            "sex": request.form.get("sex"),
            "houseNo": request.form.get("houseNo"),
            "street": request.form.get("street"),
            "barangay": request.form.get("barangay"),
            "religion": request.form.get("religion"),
            "otherReligion": request.form.get("otherReligion"),
            "contact": request.form.get("contact"),
            "dateOfInterview": request.form.get("dateOfInterview"),
        }

        # ---- Employment info ----
        employment = {
            "jobType": request.form.get("jobType"),
            "employmentStatus": request.form.get("employmentStatus"),
            "workPlace": request.form.get("workPlace"),
            "employer": request.form.get("employer"),
            "workOtherText": request.form.get("workOtherText"),
            "monthlyIncome": request.form.get("monthlyIncome"),
            "underemployedReason": request.form.get("underemployedReason"),
            "unemployedReason": request.form.get("unemployedReason"),
            "otherUnemployedText": request.form.get("otherUnemployedText"),
            "ofwStatus": request.form.get("ofwStatus"),
            "ofwCountry": request.form.get("ofwCountry"),
            "ofwOccupation": request.form.get("ofwOccupation"),
            "ofwContractPeriod": request.form.get("ofwContractPeriod"),
            "returnAbroad": request.form.get("returnAbroad"),
            "pesoInterest": request.form.get("pesoInterest"),
        }

        # ---- Youth info (if shown) ----
        youth = None
        if request.form.get("age") and 15 <= int(request.form.get("age")) <= 30:
            youth = {
                "highestEducation": request.form.get("highestEducation"),
                "stillInSchool": request.form.get("stillInSchool"),
                "reasonLeavingSchool": request.form.get("reasonLeavingSchool"),
                "otherReason": request.form.get("otherReason"),
                "alsInterest": request.form.get("alsInterest") == "on",
                "voterStatus": request.form.get("voterStatus"),
                "status": request.form.get("youthStatus"),
                "youthMemberOrg": request.form.get("youthMemberOrg") == "on",
                "orgName": request.form.get("orgName"),
                "orgInterest": request.form.get("orgInterest"),
                "skSuggestion": request.form.get("skSuggestion"),
            }

        # ---- Children info (if shown) ----
        children = None
        if request.form.get("age") and 0 <= int(request.form.get("age")) <= 4:
            children = {
                "hasBirthCert": request.form.get("hasBirthCert") == "on",
                "immunizationStatus": request.form.get("immunizationStatus"),
                "attendsSchool": request.form.get("attendsSchool") == "on",
                "schoolName": request.form.get("schoolName"),
                "gradeLevel": request.form.get("gradeLevel"),
                "healthProblems": request.form.get("healthProblems"),
            }

        # ---- Save to database ----
        conn = get_db_connection()
        cursor = conn.cursor()
        try:
            cursor.execute("""
                INSERT INTO respondents (user_id, general_info, employment_info, youth_info, children_info)
                VALUES (%s, %s, %s, %s, %s)
            """, (
                session['user_id'],
                str(general),
                str(employment),
                str(youth) if youth else None,
                str(children) if children else None
            ))
            conn.commit()
            flash("Form submitted successfully!")
            return redirect(url_for('staff_dashboard'))
        finally:
            cursor.close()
            conn.close()

                # ---- Fetch logged-in user for sidebar ----
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
    user = cursor.fetchone()
    cursor.close()
    conn.close()

    return render_template("Forms/staff_form.html", user=user)

@app.route('/admin_forms', methods=['GET', 'POST'])
def admin_forms():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Unauthorized access")
        return redirect(url_for('login'))

    if request.method == 'POST':
        # ---- Collect general info ----
        general = {
            "lastName": request.form.get("lastName"),
            "firstName": request.form.get("firstName"),
            "middleName": request.form.get("middleName"),
            "extName": request.form.get("extName"),
            "dob": request.form.get("dob"),
            "age": request.form.get("age"),
            "sex": request.form.get("sex"),
            "houseNo": request.form.get("houseNo"),
            "street": request.form.get("street"),
            "barangay": request.form.get("barangay"),
            "religion": request.form.get("religion"),
            "otherReligion": request.form.get("otherReligion"),
            "contact": request.form.get("contact"),
            "dateOfInterview": request.form.get("dateOfInterview"),
        }

        # ---- Employment info ----
        employment = {
            "jobType": request.form.get("jobType"),
            "employmentStatus": request.form.get("employmentStatus"),
            "workPlace": request.form.get("workPlace"),
            "employer": request.form.get("employer"),
            "workOtherText": request.form.get("workOtherText"),
            "monthlyIncome": request.form.get("monthlyIncome"),
            "underemployedReason": request.form.get("underemployedReason"),
            "unemployedReason": request.form.get("unemployedReason"),
            "otherUnemployedText": request.form.get("otherUnemployedText"),
            "ofwStatus": request.form.get("ofwStatus"),
            "ofwCountry": request.form.get("ofwCountry"),
            "ofwOccupation": request.form.get("ofwOccupation"),
            "ofwContractPeriod": request.form.get("ofwContractPeriod"),
            "returnAbroad": request.form.get("returnAbroad"),
            "pesoInterest": request.form.get("pesoInterest"),
        }

        # ---- Youth info (if shown) ----
        youth = None
        if request.form.get("age") and 15 <= int(request.form.get("age")) <= 30:
            youth = {
                "highestEducation": request.form.get("highestEducation"),
                "stillInSchool": request.form.get("stillInSchool"),
                "reasonLeavingSchool": request.form.get("reasonLeavingSchool"),
                "otherReason": request.form.get("otherReason"),
                "alsInterest": request.form.get("alsInterest") == "on",
                "voterStatus": request.form.get("voterStatus"),
                "status": request.form.get("youthStatus"),
                "youthMemberOrg": request.form.get("youthMemberOrg") == "on",
                "orgName": request.form.get("orgName"),
                "orgInterest": request.form.get("orgInterest"),
                "skSuggestion": request.form.get("skSuggestion"),
            }

        # ---- Children info (if shown) ----
        children = None
        if request.form.get("age") and 0 <= int(request.form.get("age")) <= 4:
            children = {
                "hasBirthCert": request.form.get("hasBirthCert") == "on",
                "immunizationStatus": request.form.get("immunizationStatus"),
                "attendsSchool": request.form.get("attendsSchool") == "on",
                "schoolName": request.form.get("schoolName"),
                "gradeLevel": request.form.get("gradeLevel"),
                "healthProblems": request.form.get("healthProblems"),
            }

        # ---- Save to database ----
        conn = get_db_connection()
        cursor = conn.cursor()
        try:
            cursor.execute("""
                INSERT INTO respondents (user_id, general_info, employment_info, youth_info, children_info)
                VALUES (%s, %s, %s, %s, %s)
            """, (
                session['user_id'],
                str(general),
                str(employment),
                str(youth) if youth else None,
                str(children) if children else None
            ))
            conn.commit()
            flash("Form submitted successfully!")
            return redirect(url_for('dashboard_admin'))
        finally:
            cursor.close()
            conn.close()

                # ---- Fetch logged-in user for sidebar ----
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
    user = cursor.fetchone()
    cursor.close()
    conn.close()

    return render_template("Forms/admin_forms.html", user=user)


#-----------------General Info Card Form -----------------
@app.route("/general_info", methods=["GET", "POST"])
def general_info():
    if request.method == "POST":
        # Collect general info
        general = {
            "lastName": request.form.get("lastName"),
            "firstName": request.form.get("firstName"),
            "middleName": request.form.get("middleName"),
            "extName": request.form.get("extName"),
            "dob": request.form.get("dob"),
            "age": request.form.get("age"),
            "sex": request.form.get("sex"),
            "houseNo": request.form.get("houseNo"),
            "street": request.form.get("streetName"),
            "barangay": request.form.get("barangay"),
            "religion": request.form.get("religion"),
            "otherReligion": request.form.get("otherReligion"),
            "contactNo": request.form.get("contactNo"),
            "dateOfInterview": request.form.get("dateOfInterview"),
        }

        # Here you could save `general` to a database
        print(general)
        flash("General info submitted successfully!", "success")
        return redirect(url_for("general_info"))

    # Predefined options
    barangays = [
        "De La Paz","Barangay Zone I (Poblacion)","Barangay Zone II (Poblacion)",
        "Barangay Zone III (Poblacion)","Barangay Zone IV (Poblacion)",
        "Barangay Zone V (Poblacion)","Barangay Zone VI (Poblacion)",
        "Barangay Zone VII (Poblacion)","Barangay Zone VIII (Poblacion)",
        "San Antonio","San Buenaventura","San Diego","San Isidro",
        "San Jose","San Juan","San Luis","San Pablo","San Pedro",
        "San Rafael","San Roque","San Salvador","Santo Domingo","Santo Tomas"
    ]

    religions = [
        "Roman Catholic","Aglipayan","Iglesia ni Cristo","Islam (Muslim)",
        "Christian (Evangelical / Born Again / Baptist / Pentecostal / Methodist)",
        "Jehovah’s Witness","Seventh-day Adventist","Others"
    ]

    sexes = ["Male", "Female", "LGBTQ+"]

    return render_template("general_info.html", barangays=barangays, religions=religions, sexes=sexes)

#-----------------Children Info Form -----------------
@app.route("/children_info_auto", methods=["GET", "POST"])
def children_info_auto():
    if request.method == "POST":
        # You can process children form data here
        print(request.form)
        flash("Child information saved!", "success")

    return render_template("children_info_auto.html")

#-----------------Employment Info Card Form -----------------
@app.route('/employment', methods=['GET', 'POST'])
def employment():
    if request.method == 'POST':
        # Collect form data
        data = request.form.to_dict()
        print(data)  # For debugging
        return "Form submitted successfully!"

    return render_template('employment_form.html')
#------------
# VIEW FORMS
#------------
@app.route('/form/<int:form_id>')
def view_form(form_id):
    db = get_db_connection()
    cursor = db.cursor(dictionary=True)

    cursor.execute("SELECT * FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()

    cursor.execute("SELECT * FROM questions WHERE form_id = %s ORDER BY position ASC", (form_id,))
    questions = cursor.fetchall()

    for q in questions:
        cursor.execute("SELECT option_text FROM question_options WHERE question_id = %s", (q['id'],))
        q["options"] = cursor.fetchall()

    cursor.close()
    db.close()
    return render_template("Forms/view_form.html", form=form, questions=questions)

#----------------
# Delete Form 
#---------------
@app.route('/admin_trash')
def admin_trash():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM trash ORDER BY deleted_date DESC")
    items = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template('Admin_Account/admin_trash.html', items=items)

@app.route('/restore_user/<int:item_id>', methods=['POST'])
def restore_user(item_id):
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM trash WHERE id = %s AND type = 'user'", (item_id,))
    item = cursor.fetchone()

    if not item:
        flash("User not found in trash.", "error")
        return redirect(url_for('view_trash'))

    user_id = item['item_id']

    # FIXED ENUM to approved
    cursor.execute("""
        UPDATE users
        SET status = 'approved'
        WHERE id = %s
    """, (user_id,))

    cursor.execute("DELETE FROM trash WHERE id = %s", (item_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("User restored successfully!", "success")
    return redirect(url_for('user_list'))


@app.route('/restore_team/<int:trash_id>', methods=['POST'])
def restore_team(trash_id):
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get deleted team from trash
    cursor.execute("SELECT * FROM trash WHERE id = %s AND type = 'team'", (trash_id,))
    deleted_team = cursor.fetchone()
    if not deleted_team:
        flash("Team not found in trash.", "error")
        cursor.close()
        conn.close()
        return redirect(url_for('view_trash'))

    # Restore the team
    # Use a safe team_id (truncate if needed)
    team_id_safe = deleted_team['name'][:10]  # or generate a new unique one if needed
    cursor.execute("""
        INSERT INTO teams (id, team_name, team_id)
        VALUES (%s, %s, %s)
    """, (
        deleted_team['item_id'],
        deleted_team['name'],
        team_id_safe
    ))

    # Restore members from JSON
    try:
        members = json.loads(deleted_team['description'])
        for m in members:
            cursor.execute("INSERT INTO team_members (team_id, user_id) VALUES (%s, %s)", (deleted_team['item_id'], m['id']))
    except json.JSONDecodeError:
        pass  # nothing to restore

    # Remove from trash
    cursor.execute("DELETE FROM trash WHERE id = %s", (trash_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Team restored successfully!", "success")
    return redirect(url_for('teams'))

@app.route('/permanent_delete/<int:item_id>', methods=['POST'])
def permanent_delete(item_id):
    conn = get_db_connection()
    cursor = conn.cursor()

    cursor.execute("DELETE FROM trash WHERE id = %s", (item_id,))
    conn.commit()

    cursor.close()
    conn.close()

    flash("Item permanently deleted!", "success")
    return redirect(url_for('admin_trash'))

@app.route('/staff/trash_bin')
def trash_bin_staff():
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    user_id = session.get('user_id')

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch forms deleted by this staff
    cursor.execute("""
        SELECT id, item_id AS form_id, name, description, deleted_date
        FROM trash
        WHERE type = 'form' AND deleted_by = %s
        ORDER BY deleted_date DESC
    """, (user_id,))
    items = cursor.fetchall()

    cursor.close()
    conn.close()
    return render_template("Staff_Account/trash_bin_staff.html", items=items)

#---------------DELETE---------------------------
@app.route('/delete_user/<int:user_id>', methods=['POST'])
def delete_user(user_id):
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    deleted_by = session.get('email')

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get user info first
    cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))
    user = cursor.fetchone()

    if not user:
        flash("User not found.", "error")
        return redirect(url_for('user_list'))

    # Insert into trash table
    cursor.execute("""
        INSERT INTO trash (item_id, type, name, description, deleted_by)
        VALUES (%s, %s, %s, %s, %s)
    """, (
        user['id'],  
        "user",
        f"{user['first_name']} {user['last_name']}",
        user['email'],
        deleted_by
    ))

    # Soft-delete user (so they don't appear in user list)
    cursor.execute("""
        UPDATE users 
        SET status = 'deleted'
        WHERE id = %s
    """, (user_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("User moved to Trash Bin!", "success")
    return redirect(url_for('user_list'))

@app.route('/empty_trash', methods=['POST'])
def empty_trash():
    if 'user' not in session or session.get('role') != 'admin':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    # Confirmation is done in JS before form submits
    conn = get_db_connection()
    cursor = conn.cursor()

    try:
        # Permanently delete all items in trash
        cursor.execute("DELETE FROM trash")
        conn.commit()
        flash("Trash bin emptied successfully.", "success")
    except Exception as e:
        flash(f"Error emptying trash: {str(e)}", "error")
    finally:
        cursor.close()
        conn.close()

    return redirect(url_for('admin_trash'))


def cleanup_trash():
    conn = get_db_connection()
    cursor = conn.cursor()

    cursor.execute("""
        DELETE FROM trash
        WHERE deleted_date < NOW() - INTERVAL 30 DAY
    """)

    conn.commit()
    cursor.close()
    conn.close()

@app.route('/trash')
def view_trash():
    cleanup_trash()

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT 
            id,
            type,
            name,
            description,
            deleted_by AS deletedBy,
            deleted_date AS deletedDate
        FROM trash
        ORDER BY deleted_date DESC
    """)
    
    items = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template("Admin_Account/admin_trash.html", items=items)


@app.route('/delete_form/<int:form_id>', methods=['POST'])
def delete_form_action(form_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("SELECT * FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()

    if not form:
        flash("Form not found.", "error")
        return redirect(url_for('form_builder'))

    cursor.execute("""
        INSERT INTO trash (item_type, item_name, deleted_by, deleted_date, description)
        VALUES ('form', %s, %s, NOW(), %s)
    """, (
        form['name'],
        session.get('user_name', 'Admin'),
        form.get('description', 'No description')
    ))

    cursor.execute("DELETE FROM forms WHERE id = %s", (form_id,))
    conn.commit()

    cursor.close()
    conn.close()

    flash("Form moved to Trash.", "success")
    return redirect(url_for('form_builder'))

@app.route('/staff/forms/delete/<int:form_id>', methods=['POST'])
def delete_form_staff(form_id):
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    user_id = session.get('user_id')  # store user id at login
    
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get form info before deleting
    cursor.execute("SELECT title, description FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()

    if not form:
        flash("Form not found or access denied.", "error")
        cursor.close()
        conn.close()
        return redirect(url_for('form_builder_staff'))

    # Insert into trash
    cursor.execute(
        "INSERT INTO trash (item_id, type, name, description, deleted_by, deleted_date) "
        "VALUES (%s, %s, %s, %s, %s, %s)",
        (
            form_id,
            'form',
            form['title'],
            form['description'] or '',
            user_id,
            datetime.now()
        )
    )

    # Mark form as archived
    cursor.execute("UPDATE forms SET status = 'archived' WHERE id = %s", (form_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Form moved to trash.", "success")
    return redirect(url_for('trash_bin_staff'))


@app.route('/staff/trash_bin/delete/<int:item_id>', methods=['POST'])
def permanent_delete_form_staff(item_id):
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor()

    # Get form_id from trash
    cursor.execute("SELECT item_id FROM trash WHERE id = %s AND type = 'form'", (item_id,))
    result = cursor.fetchone()
    if result:
        form_id = result[0]
        # Delete from forms table
        cursor.execute("DELETE FROM forms WHERE id = %s", (form_id,))

    # Remove from trash
    cursor.execute("DELETE FROM trash WHERE id = %s", (item_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Form permanently deleted!", "success")
    return redirect(url_for('trash_bin_staff'))
#----------------
# Archieve Form 
#----------------

@app.route('/forms/<int:form_id>/archive', methods=['POST'])
def archive_form(form_id):
    if 'user' not in session or session.get('role') not in ('staff', 'admin'):
        flash("Unauthorized.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor()
    cur.execute("UPDATE forms SET is_archived = 1 WHERE id = %s", (form_id,))
    db.commit()
    cur.close()
    db.close()

    flash("Form archived successfully.", "info")
    return redirect(url_for('form_builder_staff'))

#----------------
# Restore Form 
#----------------

@app.route('/forms/<int:form_id>/restore', methods=['POST'])
def restore_form(form_id):
    if 'user' not in session or session.get('role') not in ('staff', 'admin'):
        flash("Unauthorized.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor()
    cur.execute("UPDATE forms SET is_archived = 0 WHERE id = %s", (form_id,))
    db.commit()
    cur.close()
    db.close()

    flash("Form restored.", "success")
    return redirect(url_for('archived_forms'))

@app.route('/staff/trash_bin/restore/<int:item_id>', methods=['POST'])
def restore_form_staff(item_id):
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get deleted form from trash
    cursor.execute("SELECT * FROM trash WHERE id = %s AND type = 'form'", (item_id,))
    deleted_form = cursor.fetchone()

    if not deleted_form:
        flash("Form not found in trash.", "error")
        cursor.close()
        conn.close()
        return redirect(url_for('trash_bin_staff'))

    form_id = deleted_form['item_id']

    # Restore form status
    cursor.execute("UPDATE forms SET status = 'active' WHERE id = %s", (form_id,))

    # Remove from trash
    cursor.execute("DELETE FROM trash WHERE id = %s", (item_id,))

    conn.commit()
    cursor.close()
    conn.close()

    flash("Form restored successfully!", "success")
    return redirect(url_for('trash_bin_staff'))

#----------------
# Archieved Form 
#----------------

@app.route('/forms/archived')
def archived_forms():
    if 'user' not in session or session.get('role') not in ('staff', 'admin'):
        flash("Unauthorized.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor(dictionary=True)
    cur.execute("""
        SELECT * FROM forms
        WHERE created_by = (SELECT id FROM users WHERE email=%s)
        AND is_archived = 1
        ORDER BY created_at DESC
    """, (session['user'],))
    forms = cur.fetchall()
    cur.close()
    db.close()

    return render_template("Staff_Account/archived_forms.html", forms=forms)

#----------------
# BRGY FORM BUILDER 
#----------------
@app.route('/form_builder_brgy')
def form_builder_brgy():
    if 'user' not in session or session.get('role') != 'brgy_staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    db = get_db_connection()
    cur = db.cursor(dictionary=True)

    cur.execute("""
        SELECT f.*, u.email AS creator_email 
        FROM forms f
        LEFT JOIN users u ON u.id = f.created_by
        ORDER BY f.created_at DESC
    """)
    forms = cur.fetchall()

    return render_template('Brgy_Staff_Account/form_builder_brgy.html', forms=forms)

# View / answer form
@app.route('/answer_form/<int:form_id>')
def answer_form(form_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Get the form
    cursor.execute("SELECT * FROM forms WHERE id = %s", (form_id,))
    form = cursor.fetchone()
    if not form:
        return "Form not found", 404

    # Get the questions
    cursor.execute("SELECT * FROM form_questions WHERE form_id = %s", (form_id,))
    questions = cursor.fetchall()
    
    # Add questions to form dict
    form['questions'] = []
    for q in questions:
        # Assuming you store options as JSON string
        options = json.loads(q['options']) if q.get('options') else []
        form['questions'].append({
            "id": q['id'],
            "question_text": q['question_text'],
            "question_type": q['question_type'],
            "options": options
        })

    cursor.close()
    conn.close()

    return render_template("Staff_Account/answer_form_staff.html", form=form)

#----------------
# Brgy forms
#----------------

@app.route("/brgy/forms")
def brgy_forms():
    db = get_db_connection()
    cur = db.cursor()
    cur.execute("SELECT * FROM forms")
    forms = cur.fetchall()
    return render_template("brgy_forms.html", forms=forms)

# -------------------------
# STAFF – FORMS LIST (with search + filter)
# -------------------------
@app.route('/staff/forms/list')
def form_list_staff():
    # Must be logged in and staff role
    if 'user' not in session or session.get('role') != 'staff':
        flash("Access denied.", "error")
        return redirect(url_for('login'))

    search = request.args.get('search', '').strip()
    filter_status = request.args.get('filter', 'all')

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Base query
    query = "SELECT * FROM forms WHERE is_archived = 0"
    params = []

    # Search
    if search:
        query += " AND (title LIKE %s OR description LIKE %s)"
        params.append(f"%{search}%")
        params.append(f"%{search}%")

    # Status filter
    if filter_status in ['published', 'draft']:
        query += " AND status = %s"
        params.append(filter_status)

    query += " ORDER BY title ASC"

    cursor.execute(query, params)
    forms = cursor.fetchall()

    cursor.close()
    conn.close()

    return render_template(
        'Staff_Account/form_list_staff.html',
        forms=forms,
        search=search,
        filter_status=filter_status
    )
# -------------------------
# LOGOUT
# -------------------------
@app.context_processor
def inject_user():
    from flask import session
    user = None
    if 'user_id' in session:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
        user = cursor.fetchone()
        cursor.close()
        conn.close()
    return dict(user=user)

def staff_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session or session.get('role') != 'staff':
            flash("Access denied.", "error")
            return redirect(url_for('login'))
        return f(*args, **kwargs)
    return decorated_function

@app.route('/dashboard_staff')
@staff_required
def dashboard_staff_V2():
    user_id = session['user_id']
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT * FROM users WHERE id=%s", (user_id,))
    user = cursor.fetchone()
    cursor.close()
    conn.close()
    return render_template('Staff_Account/dashboard_staff.html', user=user)


# -------------------------
# LOGOUT
# -------------------------
@app.route('/logout')
def logout():
    session.clear()
    flash("You have been logged out.", "info")
    return redirect(url_for('login'))


# -------------------------
# RUN APP
# -------------------------
if __name__ == '__main__':
    app.run(debug=True, host="0.0.0.0", port=5000)
