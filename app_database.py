from flask import Flask, render_template, redirect, url_for, request
import mysql.connector

app = Flask(__name__)

def get_db_connection():
    conn = mysql.connector.connect(
        host='localhost',
        user='root',
        password='angel_cuala15',   # your MySQL password
        database='census_portal'
    )
    return conn

# Example: Fetch residents
@app.route('/')
def login():
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM users")
    users = cursor.fetchall()
    cursor.close()
    return render_template('login.html', users=users)

@app.route('/add', methods=['POST'])
def add_users():
    Email = request.form['Email']
    Password =request.form['Password']

    conn =get_db_connection()
    cursor = conn.cursor()
    cursor.execute("""
            INSERT INTO users(Email, Password)
            VALUES(%s, %s)
    """, (Email, Password))
    conn.commit()
    conn.commit()

    return redirect('/')

if __name__ == '__main__':
    app.run(debug=True)